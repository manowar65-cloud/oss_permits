class Certinspection < ActiveRecord::Base
  include Workflowable

  MONTHS = %w[JANUARY FEBRUARY MARCH APRIL MAY JUNE JULY AUGUST SEPTEMBER OCTOBER NOVEMBER DECEMBER].freeze
  MONTH_ALIASES = {
    "JAN" => "JANUARY", "FEB" => "FEBRUARY", "MAR" => "MARCH", "APR" => "APRIL",
    "MAY" => "MAY", "JUN" => "JUNE", "JUL" => "JULY", "AUG" => "AUGUST",
    "SEP" => "SEPTEMBER", "SEPT" => "SEPTEMBER", "OCT" => "OCTOBER",
    "NOV" => "NOVEMBER", "DEC" => "DECEMBER"
  }.freeze

#acts_as_reportable
  has_many :payments, as: :paymentable, dependent: :destroy

  validates :Permit, :Street_Name, :Street_Number, :Owner, :Parcel, presence: true
  validates_uniqueness_of :Permit
  before_validation :normalize_notify_month_value
  before_validation :assign_notify_from_issue

  belongs_to :assessor, foreign_key: "Parcel", primary_key: "ACCOUNT_NO", optional: true
  has_many :inspections, foreign_key: "Permit", primary_key: "Permit"

  def self.normalize_month(value)
    raw = value.to_s.upcase.gsub(/[^A-Z]/, "")
    return if raw.blank?
    return raw if MONTHS.include?(raw)

    MONTH_ALIASES[raw]
  end

  def self.month_match_values(month)
    canonical = normalize_month(month)
    return [] if canonical.blank?

    aliases = MONTH_ALIASES.select { |_, full| full == canonical }.keys
    [canonical, canonical[0, 3], *aliases].uniq
  end

  def self.due_this_month(as_of: Date.current)
    renewable_this_month(as_of: as_of)
  end

  def self.cycle_this_month(as_of: Date.current)
    remaining_ids = renewable_this_month(as_of: as_of).pluck(:id)
    created_ids = created_this_month(as_of: as_of).pluck(:id)
    ids = (remaining_ids + created_ids).uniq
    ids.empty? ? none : where(id: ids)
  end

  def self.created_this_month(as_of: Date.current)
    return none unless column_names.include?("Source_Permit")

    month = as_of.strftime("%B").upcase
    year = as_of.year
    active.where.not(Source_Permit: [nil, ""]).where("IFNULL(Notify_Year, 0) = ?", year).where(
      "UPPER(REPLACE(IFNULL(Notify_Month,''), ' ', '')) IN (?)",
      month_match_values(month)
    )
  end

  def self.expired(as_of: Date.current)
    year = as_of.year
    rel = all
    rel = rel.where("inactive IS NULL OR inactive = ?", false) if column_names.include?("inactive")
    if column_names.include?("status")
      rel = rel.where("status IS NULL OR status != ?", statuses[:closed])
    end
    rel = rel.where(
      "Date_Issued < ? OR (Date_Issued IS NULL AND IFNULL(Notify_Year, 0) < ?)",
      as_of.beginning_of_year,
      year
    )
    if column_names.include?("Source_Permit")
      issued_sources = where.not(Source_Permit: [nil, ""]).where.not(Date_Issued: nil).select(:Source_Permit)
      rel = rel.where.not(Permit: issued_sources)
    end
    rel
  end

  def self.active
    if column_names.include?("inactive")
      where("inactive IS NULL OR inactive = ?", false)
    else
      all
    end
  end

  def self.renewable_this_month(as_of: Date.current)
    month = as_of.strftime("%B").upcase
    year = as_of.year
    rel = active.where("IFNULL(Notify_Year, 0) <= ?", year).where(
      "UPPER(REPLACE(IFNULL(Notify_Month,''), ' ', '')) IN (?)",
      month_match_values(month)
    )
    if column_names.include?("status")
      rel = rel.where("status IS NULL OR status != ?", statuses[:closed])
    end
    rows = rel.to_a

    rows.reject! { |ci| ci.Parcel.blank? }

    created = rows.select { |ci| ci.Notify_Year.to_i == year && ci.Date_Issued.blank? }
    claimed = []
    renewed_keys = created.map { |ci| premises_key(ci) }
    if column_names.include?("Source_Permit")
      clones = rows.select { |ci| ci.Source_Permit.present? }
      claimed = clones.map(&:Source_Permit)
      renewed_keys |= clones.map { |ci| premises_key(ci) }
    end
    rows.reject! do |ci|
      created.include?(ci) ||
        (ci.has_attribute?(:Source_Permit) && ci.Source_Permit.present?) ||
        claimed.include?(ci.Permit) ||
        renewed_keys.include?(premises_key(ci))
    end

    latest_ids = rows.sort_by { |ci| [ci.Date_Issued || Date.new(1), ci.id] }.reverse
      .each_with_object({}) do |ci, seen|
        seen[premises_key(ci)] ||= ci.id
      end.values
    latest_ids.empty? ? none : where(id: latest_ids)
  end

  def self.premises_key(ci)
    [ci.Parcel.to_s.strip, ci.Unit.to_i]
  end
  private_class_method :premises_key

  def inactive?
    has_attribute?(:inactive) && self[:inactive] == true
  end

  def awaiting_payment?
    read_status.to_i == self.class.statuses[:payment_required] &&
      self.Payment_Date.blank? &&
      !payments.completed.exists?
  end

  def cycle_created?
    has_attribute?(:Source_Permit) && self.Source_Permit.present?
  end

  def cycle_paid?
    return false unless cycle_created?

    self.Payment_Date.present? ||
      payments.completed.exists? ||
      [9, 10, 11].include?(read_status.to_i)
  end

  def cycle_inspected?
    return false unless cycle_created?

    self.Inspection_Date.present? ||
      read_status.to_i == self.class.statuses[:issued] ||
      (self.Date_Issued.present? && self.Date_Issued.year >= Date.current.year)
  end

  def cycle_completed?
    cycle_created? && cycle_paid? && cycle_inspected?
  end

  def cycle_status
    return "Not created" unless cycle_created?
    return "Complete" if cycle_completed?
    return "Paid" if cycle_paid?

    "Created"
  end

  def cycle_flag(value)
    value ? "Yes" : "No"
  end

  def inspection_allowed?
    !inactive? && !awaiting_payment?
  end

  def record_passed_final!(at:)
    inspected_on = at.respond_to?(:to_date) ? at.to_date : Date.current
    self.Inspection_Date = inspected_on
    self.Date_Issued = inspected_on
    self.Date_Expires = inspected_on + 1.year
    self.Notify_Month = self.class.normalize_month(self.Notify_Month) || inspected_on.strftime("%B").upcase
    self.Notify_Year = inspected_on.year + 1
    save!
    if has_attribute?(:status)
      update_columns(status: self.class.statuses[:issued])
    end
    close_predecessor!
  end

  def close_predecessor!
    return unless has_attribute?(:Source_Permit) && self.Source_Permit.present?

    pred = self.class.find_by(Permit: self.Source_Permit)
    return unless pred
    return if pred.has_attribute?(:status) && pred.read_status.to_i == self.class.statuses[:closed]

    pred.update_columns(status: self.class.statuses[:closed]) if pred.has_attribute?(:status)
  end

  def deactivate!(reason:, by: nil)
    note = reason.to_s.strip
    raise ArgumentError, "A note is required to close or deactivate this certificate" if note.blank?

    old = has_attribute?(:status) ? status_symbol.to_s : nil
    attrs = {}
    attrs[:inactive] = true if has_attribute?(:inactive)
    attrs[:status] = self.class.statuses[:closed] if has_attribute?(:status)
    update_columns(attrs) if attrs.any?
    status_histories.create!(
      old_status: old,
      new_status: "inactive",
      changed_by: by,
      change_reason: note
    )
  end

  def fill_parcel_from_assessor!
    return if self.Parcel.present?

    account = ParcelLookup.account_no(street_number: self.Street_Number, street: self.Street_Name, unit: self.Unit)
    return unless account

    self.Parcel = account
    update_columns(Parcel: account) if persisted?
    account
  end

  def self.allocate_ci_permit!
    pn = Permitnumber.first
    raise ActiveRecord::RecordNotFound, "Permit numbers are not set up" unless pn

    loop do
      n = pn.cinumber.to_i
      n = 1 if n <= 0
      year = pn.year.to_s.presence || Date.current.strftime("%y")
      pad = n >= 1000 ? "" : n >= 100 ? "0" : n >= 10 ? "00" : "000"
      candidate = "#{year}#{pad}#{n}"
      pn.increment!(:cinumber)
      pn.reload
      return candidate unless exists?(Permit: candidate)
    end
  end

  def renew!(permit_number: nil)
    fill_parcel_from_assessor!
    permit_number = self.class.allocate_ci_permit! if permit_number.blank?
    copied = attributes.except(
      "id", "Permit", "Inspection_Date", "Date_Issued", "Date_Expires",
      "Payment_Date", "Check_Number",
      "created_at", "updated_at", "status", "Source_Permit", "inactive"
    )
    successor = self.class.new(copied)
    successor.Permit = permit_number
    successor.Inspection_Date = nil
    successor.Date_Issued = nil
    successor.Date_Expires = nil
    successor.Payment_Date = nil
    successor.Check_Number = nil
    successor.Notify_Month = self.class.normalize_month(self.Notify_Month) || Date.current.strftime("%B").upcase
    successor.Notify_Year = Date.current.year
    successor.Source_Permit = self.Permit if successor.has_attribute?(:Source_Permit)
    successor.inactive = false if successor.has_attribute?(:inactive)
    successor.save!
    if successor.has_attribute?(:status)
      successor.update_columns(status: self.class.statuses[:payment_required])
    end
    successor.close_predecessor!
    successor
  end

  def self.backfill_cycle_links!(as_of: Date.current)
    return 0 unless column_names.include?("Source_Permit")

    year = as_of.year
    linked = 0
    where(Date_Issued: nil).where(Notify_Year: year).find_each do |neu|
      next if neu.Source_Permit.present?
      next if neu.Parcel.blank?

      pred = where(Parcel: neu.Parcel)
        .where("IFNULL(Unit,0) = ?", neu.Unit.to_i)
        .where.not(Permit: neu.Permit)
        .where.not(Date_Issued: nil)
        .where(
          "UPPER(REPLACE(IFNULL(Notify_Month,''), ' ', '')) IN (?)",
          month_match_values(neu.Notify_Month.presence || as_of.strftime("%B"))
        )
        .order(Date_Issued: :desc, id: :desc)
        .first
      next unless pred

      neu.Source_Permit = pred.Permit
      neu.update_columns(Source_Permit: pred.Permit)
      neu.close_predecessor!
      linked += 1
    end
    linked
  end

  def self.renew_due!(as_of: Date.current)
    renewable_this_month(as_of: as_of).pluck(:id).filter_map { |id| yield find(id) if block_given? }
  end

  def mailing_name
    assessor&.owner_line.presence || self.Owner
  end

  def mailing_address_lines
    if assessor&.mailing_street.present?
      city_line = [assessor.CITY, assessor.STATE_OR_COUNTRY].compact_blank.join(", ")
      city_line = [city_line, assessor.ZIP_CODE].compact_blank.join(" ")
      [assessor.mailing_street, city_line].compact_blank
    else
      street = ["#{self.Street_Number} #{self.Street_Name}".strip, (self.Unit.present? && self.Unit.to_s != "0" ? "Unit #{self.Unit}" : nil)].compact_blank.join(", ")
      city_line = [self.City, self.State].compact_blank.join(", ")
      city_line = [city_line, self.Zip].compact_blank.join(" ")
      [street, city_line].compact_blank
    end
  end

  def premises_line
    ["#{self.Street_Number} #{self.Street_Name}".strip, (self.Unit.present? && self.Unit.to_s != "0" ? "Unit #{self.Unit}" : nil)].compact_blank.join(", ")
  end

  private

  def normalize_notify_month_value
    self.Notify_Month = self.class.normalize_month(self.Notify_Month) if self.Notify_Month.present?
  end

  def assign_notify_from_issue
    return unless self.Date_Issued

    self.Notify_Month ||= self.Date_Issued.strftime("%B").upcase
    self.Notify_Year ||= (self.Date_Expires&.year || self.Date_Issued.year + 1)
  end

  def self.search(from, to, type, search_by, search, search_by2, search2, search3, page, sort, sort2)
    # Validate search_by to prevent SQL injection
    valid_columns = column_names
    search_by = valid_columns.include?(search_by) ? search_by : 'Permit'
    search_by2 = valid_columns.include?(search_by2) ? search_by2 : 'Permit'

    search_conditions = case
    when search.present? && search2.blank? && search3.blank? && from.present? && to.present?
      [Arel.sql("#{search_by} LIKE ? AND Date_Issued BETWEEN ? AND ?"), "%#{search}%", from, to]
    when search.present? && search2.blank? && search3.blank? && from.blank? && to.blank?
      [Arel.sql("#{search_by} LIKE ?"), "%#{search}%"]
    when search.present? && search2.present? && search3.blank? && from.present? && to.present?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ? AND Date_Issued BETWEEN ? AND ?"), "%#{search}%", "%#{search2}%", from, to]
    when search.present? && search2.present? && search3.blank? && from.blank? && to.blank?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ?"), "%#{search}%", "%#{search2}%"]
    when search.present? && search2.present? && search3.present? && from.present? && to.present?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ? AND Unit = ? AND Date_Issued BETWEEN ? AND ?"), "%#{search}%", "%#{search2}%", search3, from, to]
    when search.present? && search2.present? && search3.present? && from.blank? && to.blank?
      [Arel.sql("#{search_by} LIKE ? AND #{search_by2} LIKE ? AND Unit = ?"), "%#{search}%", "%#{search2}%", search3]
    when search.blank? && search2.blank? && search3.blank? && from.present? && to.present?
      [Arel.sql("Date_Issued BETWEEN ? AND ?"), from, to]
    else
      []
    end

    query = search_conditions.empty? ? all : where(search_conditions)
    sort_column = valid_columns.include?(sort2.to_s.split.first) ? sort2.to_s.split.first : "Date_Issued"
    html_sort = valid_columns.include?(sort.to_s.split.first) ? sort : "Date_Issued ASC"
    if type == "PDF" || type == "CSV"
      query.order(Arel.sql("#{sort_column} ASC"))
    else
      query.order(Arel.sql(html_sort.to_s))
    end
  end
end
