class FeeRevenue
  GRAINS = %w[week month year].freeze

  def self.snapshot(grain: "month", as_of: Date.current, compare_to: nil)
    grain = "month" unless GRAINS.include?(grain.to_s)
    as_of = cap_to_present(parse_period(as_of, grain) || Date.current, grain)
    compare_to = cap_to_present(parse_period(compare_to, grain) || previous_as_of(grain, as_of), grain)
    current = range_for(grain, as_of)
    previous = range_for(grain, compare_to)
    current_rows = ReceiptReport.rows(from: current.begin, to: current.end)
    previous_rows = ReceiptReport.rows(from: previous.begin, to: previous.end)
    {
      grain: grain,
      as_of: as_of,
      compare_to: compare_to,
      current_start: current.begin,
      previous_start: previous.begin,
      current_label: choice_label(grain, current.begin),
      previous_label: choice_label(grain, previous.begin),
      current_range_text: range_text(current),
      previous_range_text: range_text(previous),
      current_choices: period_choices(grain, current.begin),
      previous_choices: period_choices(grain, previous.begin),
      current_total: ReceiptReport.total(current_rows),
      previous_total: ReceiptReport.total(previous_rows),
      bars: bars_for(grain, current, current_rows, previous_rows)
    }
  end

  def self.parse_period(value, grain)
    return if value.blank?
    str = value.to_s.strip
    case grain.to_s
    when "week"
      if str =~ /\A(\d{4})-W(\d{2})\z/i
        Date.commercial(Regexp.last_match(1).to_i, Regexp.last_match(2).to_i, 1)
      else
        parse_date(value)&.beginning_of_week
      end
    when "year"
      if str =~ /\A(\d{4})\z/
        Date.new(Regexp.last_match(1).to_i, 1, 1)
      else
        parse_date(value)&.beginning_of_year
      end
    else
      if str =~ /\A(\d{4})-(\d{2})\z/ && Regexp.last_match(2).to_i.between?(1, 12)
        Date.new(Regexp.last_match(1).to_i, Regexp.last_match(2).to_i, 1)
      else
        parse_date(value)&.beginning_of_month
      end
    end
  end

  def self.cap_to_present(date, grain)
    today = Date.current
    return date if date <= today

    case grain.to_s
    when "year" then today.beginning_of_year
    when "week" then today.beginning_of_week
    else today.beginning_of_month
    end
  end

  def self.parse_date(value)
    return if value.blank?
    value.to_date
  rescue ArgumentError, TypeError
    nil
  end

  def self.range_for(grain, as_of)
    case grain
    when "week" then as_of.beginning_of_week..as_of.end_of_week
    when "year" then as_of.beginning_of_year..as_of.end_of_year
    else as_of.beginning_of_month..as_of.end_of_month
    end
  end

  def self.previous_as_of(grain, as_of)
    case grain
    when "week" then as_of - 7
    when "year" then as_of.prev_year
    else as_of.prev_month
    end
  end

  def self.choice_label(grain, date)
    range = range_for(grain, date)
    case grain
    when "week" then "#{range.begin.strftime("%b %-d")}–#{range.end.strftime("%b %-d, %Y")}"
    when "year" then date.year.to_s
    else date.strftime("%B %Y")
    end
  end

  def self.range_text(range)
    a = range.begin
    b = range.end
    if a.year == b.year && a.month == b.month
      "#{a.strftime("%b %-d")}–#{b.strftime("%-d, %Y")}"
    elsif a.year == b.year
      "#{a.strftime("%b %-d")}–#{b.strftime("%b %-d, %Y")}"
    else
      "#{a.strftime("%b %-d, %Y")}–#{b.strftime("%b %-d, %Y")}"
    end
  end

  def self.period_choices(grain, selected, around: Date.current)
    selected_date = parse_period(selected, grain) || around
    dates = period_choice_dates(grain, around)
    anchor = range_for(grain, selected_date).begin
    (dates + [anchor]).uniq.map { |date| [choice_label(grain, date), date.iso8601] }
  end

  def self.bars_for(grain, current_range, current_rows, previous_rows)
    keys = bucket_keys(grain, current_range)
    current_sums = sums_by_bucket(grain, current_rows)
    previous_sums = sums_by_bucket(grain, previous_rows)
    keys.map do |key|
      {
        label: bucket_label(grain, key),
        current: current_sums[key].to_d,
        previous: previous_sums[key].to_d
      }
    end
  end

  def self.period_choice_dates(grain, around)
    around = around.to_date
    case grain
    when "week"
      start = around.beginning_of_week
      (0..20).map { |i| start - (i * 7) }
    when "year"
      (0..14).map { |i| Date.new(around.year - i, 1, 1) }
    else
      start = around.beginning_of_month
      (0..35).map { |i| start << i }
    end
  end

  def self.bucket_keys(grain, range)
    case grain
    when "week" then (1..7).to_a
    when "year" then (1..12).to_a
    else (1..range.end.day).to_a
    end
  end

  def self.sums_by_bucket(grain, rows)
    rows.each_with_object(Hash.new(0.to_d)) do |row, sums|
      next unless row.date
      sums[bucket_key(grain, row.date)] += row.amount.to_d
    end
  end

  def self.bucket_key(grain, date)
    case grain
    when "week" then date.cwday
    when "year" then date.month
    else date.day
    end
  end

  def self.bucket_label(grain, key)
    case grain
    when "week" then Date::ABBR_DAYNAMES[key == 7 ? 0 : key]
    when "year" then Date::ABBR_MONTHNAMES[key]
    else key.to_s
    end
  end
  private_class_method :bucket_keys, :sums_by_bucket, :bucket_key, :bucket_label, :bars_for, :period_choice_dates
end
