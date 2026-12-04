# Combines Electric/Building/Plumbing rows a staff user should see on the
# workflow dashboard. Not an ActiveRecord relation — responds to overdue /
# requires_attention with arrays.
class AssignedPermitSet
  def initialize(user)
    @user = user
  end

  def overdue
    each_class { |klass, scope| klass.column_names.include?("due_date") ? scope.overdue.to_a : [] }
  end

  def requires_attention
    each_class { |klass, scope| scope.requires_attention.to_a }
  end

  def to_a
    each_class { |_klass, scope| scope.to_a }
  end

  private

  def each_class
    @user.assigned_permit_classes.flat_map { |klass| yield(klass, klass.all) }
  end
end
