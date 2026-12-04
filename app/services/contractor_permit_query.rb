class ContractorPermitQuery
  FILTERS = %w[draft submitted under_review payment open].freeze
  CLOSED_STATUSES = [11, 12, 13].freeze
  PREVIEW = 5
  TITLES = {
    "draft" => "Draft applications",
    "submitted" => "Submitted applications",
    "under_review" => "Under review",
    "payment" => "Approved / payment required",
    "open" => "Open permits"
  }.freeze

  def initialize(contractor)
    @contractor = contractor
  end

  def for(filter)
    case filter.to_s
    when "draft" then combine(app_prefix: true, statuses: [0])
    when "submitted" then combine(app_prefix: true, statuses: [1])
    when "under_review" then combine(app_prefix: true, statuses: [2, 3])
    when "payment" then combine(app_prefix: true, statuses: [4, 8])
    when "open" then combine(app_prefix: false, exclude_statuses: CLOSED_STATUSES)
    else []
    end
  end

  def preview(filter)
    self.for(filter).first(PREVIEW)
  end

  def count(filter)
    self.for(filter).size
  end

  def totals
    FILTERS.index_with { |filter| count(filter) }
  end

  def counts_by_type(filter)
    self.for(filter).group_by { |permit| index_type(permit) }.transform_values(&:size)
  end

  def self.index_type(permit)
    return permit.class.name unless permit.is_a?(Plumbing)

    permit.try(:Permit_Type).to_s == "Gas" ? "Gas" : "Plumbing"
  end

  def index_type(permit)
    self.class.index_type(permit)
  end

  private

  def combine(app_prefix:, statuses: nil, exclude_statuses: nil)
    relations.map do |rel|
      rel = app_prefix ? rel.where("Permit LIKE ?", "APP%") : rel.where.not("Permit LIKE ?", "APP%")
      rel = rel.where(status: statuses) if statuses
      rel = rel.where.not(status: exclude_statuses) if exclude_statuses
      rel.to_a
    end.flatten.sort_by { |permit| permit.updated_at || permit.created_at || Time.at(0) }.reverse
  end

  def relations
    [electric_relation, plumbing_relation, building_relation]
  end

  def electric_relation
    ids = (@contractor.firm_permits.pluck(:id) + @contractor.licensee_permits.pluck(:id)).uniq
    ids.empty? ? Electric.none : Electric.where(id: ids)
  end

  def plumbing_relation
    @contractor.plumber_permits
  end

  def building_relation
    @contractor.contractor_permits
  end
end
