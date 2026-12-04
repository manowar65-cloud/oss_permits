class DashboardInspectionQuery
  PREVIEW = 8
  UPCOMING_DAYS = 3
  COMPLETED_DAYS = 2
  ELECTRIC_CLASSES = [
    "A", "AA", "E", "EE", "JR", "MR", "C", "D",
    "ELECTRIC", "MASTER ELECTRICIAN", "JOURNEYMAN ELECTRICIAN"
  ].freeze
  PLUMBING_CLASSES = ["MASTER PLUMBER", "JOURNEYMAN PLUMBER"].freeze
  BUILDING_CLASSES = ["CONSTRUCTION SUPERVISOR"].freeze

  def self.for_staff(user)
    return [] unless user

    scope = Inspection.all
    scope = scope.where(Inspector: user.name) unless user.admin? || user.has_role?("Manager")
    windowed(scope)
  end

  def self.for_contractor(contractor)
    return [] unless contractor

    scopes = []
    klass = contractor.LicenseClass.to_s.upcase

    if ELECTRIC_CLASSES.include?(klass)
      numbers = (
        contractor.firm_permits.pluck(:Permit) +
          contractor.licensee_permits.pluck(:Permit)
      ).compact.uniq
      scopes << Inspection.where(permitType: "Electric", Permit: numbers) if numbers.any?
    end

    if PLUMBING_CLASSES.include?(klass)
      numbers = contractor.plumber_permits.pluck(:Permit).compact.uniq
      scopes << Inspection.where(permitType: %w[Plumbing Gas Plumbing/Gas], Permit: numbers) if numbers.any?
    end

    if BUILDING_CLASSES.include?(klass)
      numbers = contractor.contractor_permits.pluck(:Permit).compact.uniq
      scopes << Inspection.where(permitType: "Building", Permit: numbers) if numbers.any?
    end

    return [] if scopes.empty?

    windowed(scopes.reduce { |combined, rel| combined.or(rel) })
  end

  def self.windowed(scope)
    start_of_today = Time.zone.now.beginning_of_day
    upcoming_end = start_of_today + UPCOMING_DAYS.days + 1.day - 1.second
    completed_start = COMPLETED_DAYS.days.ago.beginning_of_day
    completed_end = Time.zone.now.end_of_day

    upcoming = scope.where("Pass IS NULL OR Pass = ?", false)
                    .where("Fail IS NULL OR Fail = ?", false)
                    .where(ApptStart: start_of_today..upcoming_end)
    completed = scope.where("Pass = ? OR Fail = ?", true, true)
                     .where(ApptStart: completed_start..completed_end)

    sort_for_dashboard((upcoming.to_a + completed.to_a).uniq)
  end

  def self.sort_for_dashboard(records)
    today = Date.current
    records.sort_by do |inspection|
      date = inspection.ApptStart.to_date
      done = inspection.Pass == true || inspection.Fail == true
      [done ? 1 : 0, date == today ? 0 : 1, inspection.ApptStart]
    end
  end
end
