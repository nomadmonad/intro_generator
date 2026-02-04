#!/usr/bin/env ruby
# frozen_string_literal: true

require 'bundler/setup'
require 'net/http'
require 'json'
require 'uri'

# ConfEngine Session Introduction Generator
# セッションのスケジュール情報を取得し、テンプレートから説明テキストを生成する
class SessionIntroductionGenerator
  API_BASE_URL = 'https://confengine.com/api/v3/conferences'
  TIMEOUT_SECONDS = 30
  # SEPARATOR = '======================='

  def initialize(conference_id, template_file, output_file)
    @conference_id = conference_id
    @template_file = template_file
    @output_file = output_file
  end

  def run
    validate_template_file!
    schedule_data = fetch_schedule
    sessions = parse_sessions(schedule_data)
    sessions = filter_and_sort_sessions(sessions)
    output = generate_output(sessions)
    write_output(output)
    puts "出力完了: #{@output_file}"
  end

  private

  def validate_template_file!
    unless File.exist?(@template_file)
      abort "エラー: テンプレートファイルが見つかりません: #{@template_file}"
    end
  end

  def fetch_schedule
    uri = URI("#{API_BASE_URL}/#{@conference_id}/schedule")

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = TIMEOUT_SECONDS
    http.read_timeout = TIMEOUT_SECONDS

    request = Net::HTTP::Get.new(uri)

    begin
      response = http.request(request)
    rescue Net::OpenTimeout, Net::ReadTimeout
      abort "エラー: リクエストがタイムアウトしました (#{TIMEOUT_SECONDS}秒)"
    rescue StandardError => e
      abort "エラー: リクエスト中にエラーが発生しました: #{e.message}"
    end

    unless response.code == '200'
      abort "エラー: カンファレンスが見つかりません (HTTP #{response.code}): #{@conference_id}"
    end

    begin
      JSON.parse(response.body)
    rescue JSON::ParserError => e
      abort "エラー: JSONのパースに失敗しました: #{e.message}"
    end
  end

  def parse_sessions(schedule_data)
    conf_schedule = schedule_data['conf_schedule']

    if conf_schedule.nil? || conf_schedule.empty?
      abort 'エラー: セッション情報が空です'
    end

    sessions = []

    # conf_schedule 構造:
    # [
    #   {
    #     "day" => epoch,
    #     "schedule_days" => [
    #       {
    #         "day" => epoch,
    #         "sessions" => [
    #           { "timestamp" => [session, ...] },
    #           ...
    #         ]
    #       }
    #     ]
    #   },
    #   ...
    # ]
    conf_schedule.each do |day_data|
      schedule_days = day_data['schedule_days'] || []
      schedule_days.each do |schedule_day|
        timeslot_list = schedule_day['sessions'] || []
        timeslot_list.each do |timeslot_hash|
          timeslot_hash.each_value do |session_array|
            next unless session_array.is_a?(Array)

            session_array.each do |session|
              sessions << session
            end
          end
        end
      end
    end

    if sessions.empty?
      abort 'エラー: セッション情報のパースに失敗しました'
    end

    sessions
  end

  def filter_and_sort_sessions(sessions)
    # username が空でないセッションのみを抽出
    filtered = sessions.reject { |s| s['username'].to_s.strip.empty? }

    # start_time 昇順、同じ時刻なら room のアルファベット順
    filtered.sort_by do |session|
      slot = session['slot'] || []
      start_time = slot[0] || 0
      room = session['room'] || ''
      [start_time, room]
    end
  end

  def generate_output(sessions)
    template = File.read(@template_file, encoding: 'UTF-8')

    sessions.map do |session|
      text = apply_template(template, session)
      "#{text}\n"
    end.join
  end

  def apply_template(template, session)
    start_time = extract_time_from_timeslot(session['timeslot'])
    end_time = calculate_end_time(session)

    speakers = extract_speakers(session)
    title = session['title'] || ''
    url = session['url'] || ''
    tags = session['labels'] || ''

    result = template.dup
    result.gsub!('${start_time}', start_time)
    result.gsub!('${end_time}', end_time)
    result.gsub!('${speakers_name}', speakers)
    result.gsub!('${title}', title)
    result.gsub!('${url}', url)
    result.gsub!('${tags}', tags)

    # 未定義のテンプレート変数を空文字列に変換
    result.gsub(/\$\{[^}]+\}/, '')
  end

  def extract_time_from_timeslot(timeslot)
    return '' if timeslot.nil? || timeslot.empty?

    # timeslot format: "2026-01-06 10:00:00"
    if timeslot =~ /(\d{2}):(\d{2}):\d{2}$/
      format('%02d:%02d', Regexp.last_match(1).to_i, Regexp.last_match(2).to_i)
    else
      ''
    end
  end

  def calculate_end_time(session)
    slot = session['slot'] || []
    start_epoch = slot[0]
    end_epoch = slot[1]

    return '' if start_epoch.nil? || end_epoch.nil?

    # duration を使って終了時刻を計算
    # slot[0] と slot[1] の差から終了時刻を求める
    start_time = extract_time_from_timeslot(session['timeslot'])
    return '' if start_time.empty?

    duration_seconds = end_epoch - start_epoch
    start_parts = start_time.split(':')
    start_minutes = start_parts[0].to_i * 60 + start_parts[1].to_i
    end_minutes = start_minutes + (duration_seconds / 60)

    hours = end_minutes / 60
    minutes = end_minutes % 60
    format('%02d:%02d', hours % 24, minutes)
  end

  def extract_speakers(session)
    speakers = session['speakers'] || []
    return '' if speakers.empty?

    speakers.map { |s| s['name'] }.compact.join(', ')
  end

  def write_output(output)
    File.write(@output_file, output, encoding: 'UTF-8')
  end
end

# メイン処理
if ARGV.length != 3
  puts 'Usage: bundle exec ruby session_introduction_generator.rb <conference_id> <template_file> <out_file>'
  puts ''
  puts 'Arguments:'
  puts '  conference_id  - ConfEngine のカンファレンスID (例: regional-scrum-gathering-tokyo-2026)'
  puts '  template_file  - テンプレートファイルのパス'
  puts '  out_file       - 出力先ファイルのパス'
  exit 1
end

conference_id = ARGV[0]
template_file = ARGV[1]
output_file = ARGV[2]

generator = SessionIntroductionGenerator.new(conference_id, template_file, output_file)
generator.run
