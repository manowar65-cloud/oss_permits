class ReceiptReport
  Row = Struct.new(:date, :kind, :number, :address, :description, :amount, :check, keyword_init: true)

  HEADERS = %w[Date Type Number Address Description Amount Check].freeze

  def self.rows(from:, to:)
    (payment_rows(from, to) + legacy_rows(from, to)).sort_by { |row|
      [row.date || Date.new(1), row.kind.to_s, row.number.to_s]
    }
  end

  def self.total(rows)
    rows.sum { |row| row.amount.to_d }
  end

  def self.table(rows, **)
    row_lines(rows)
  end

  def self.month_totals(rows)
    grouped_by_month(rows).map { |month, group|
      { month: month, label: month_label(month), count: group.size, total: total(group) }
    }
  end

  def self.month_summary_rows(rows)
    month_totals(rows).map { |month| [month[:label], month[:count], money(month[:total])] } +
      [["Grand total", Array(rows).size, money(total(rows))]]
  end

  def self.csv(from:, to:)
    list = rows(from: from, to: to)
    CSV.generate do |csv|
      csv << ["Receipts", from.strftime("%m/%d/%Y"), "through", to.strftime("%m/%d/%Y")]
      csv << []
      csv << ["Totals by month"]
      csv << ["Month", "Count", "Total"]
      month_summary_rows(list).each { |line| csv << line }
      csv << []
      csv << HEADERS
      table(list).each { |line| csv << line }
    end
  end

  def self.payment_rows(from, to)
    Payment.completed.where("DATE(COALESCE(processed_at, created_at)) BETWEEN ? AND ?", from, to).filter_map do |payment|
      record = payment.paymentable
      Row.new(
        date: (payment.processed_at || payment.created_at)&.to_date,
        kind: payment.paymentable_type.to_s,
        number: record.try(:Permit) || record.try(:CONumber) || payment.payment_number,
        address: address_for(record),
        description: record.try(:Description) || record.try(:Type) || record.try(:Name),
        amount: payment.amount,
        check: payment.notes.to_s[/Check #(\S+)/, 1]
      )
    end
  end
  private_class_method :payment_rows

  def self.legacy_rows(from, to)
    [
      ["Electric", Electric.where(Payment_Date: from..to)],
      ["Building", Building.where(Payment_Date: from..to)],
      ["Plumbing", Plumbing.where(Payment_Date: from..to)],
      ["Certinspection", Certinspection.where(Payment_Date: from..to)],
      ["Cofo", Cofo.where(Payment_Date: from..to)],
      ["Miscreceipt", Miscreceipt.where(Payment_Date: from..to)]
    ].flat_map do |kind, scope|
      scope.filter_map do |record|
        next if record.respond_to?(:payments) && record.payments.completed.exists?

        Row.new(
          date: record.Payment_Date,
          kind: kind,
          number: record.try(:Permit) || record.try(:CONumber) || record.id,
          address: address_for(record),
          description: record.try(:Description) || record.try(:Type) || record.try(:Name),
          amount: record.Fee,
          check: record.try(:Check_Number)
        )
      end
    end
  end
  private_class_method :legacy_rows

  def self.address_for(record)
    return unless record

    ["#{record.try(:Street_Number)} #{record.try(:Street_Name)}".strip.presence, record.try(:Address)].compact_blank.first
  end

  def self.row_lines(rows)
    Array(rows).map { |row|
      [
        row.date&.strftime("%m/%d/%Y"),
        row.kind,
        row.number,
        row.address,
        row.description,
        money(row.amount),
        row.check
      ]
    }
  end

  def self.grouped_by_month(rows)
    Array(rows).group_by { |row| row.date&.beginning_of_month }.sort_by { |month, _| month || Date.new(1) }
  end

  def self.month_label(month)
    month ? month.strftime("%B %Y") : "No date"
  end

  def self.money(amount)
    ActionController::Base.helpers.number_to_currency(amount)
  end
  private_class_method :address_for, :row_lines, :grouped_by_month, :month_label, :money
end
