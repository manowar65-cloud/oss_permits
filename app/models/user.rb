# app/models/user.rb
class User < ApplicationRecord
  
  devise :database_authenticatable, :registerable, :timeoutable, :recoverable, :rememberable, :trackable, :validatable, :lockable
   serialize :roles, coder: YAML, type: Array
  before_validation :assign_ics_feed_token, on: :create
   
   # serialize :inspector_types, coder: JSON, type: Array

  has_many :inspections, foreign_key: "Inspector", primary_key: "name", class_name: "Inspection"

  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/, message: "Invalid email" }
  validates :name, presence: true, length: { maximum: 255 }
  validates :title, length: { maximum: 255 }, allow_blank: true
  #Removed inspector from roles 6/14/25
  validates :roles, inclusion: { in: %w[admin user guest Online Electric Building Plumbing Gas Plumbing/Gas Manager Clerk Ci Co Template Ticket], message: "%{value} is not a valid role", allow_nil: true }, if: :roles_valid?
  # validates :inspector_types, inclusion: { in: %w[Electric Building Plumbing Gas Plumbing/Gas Manager Clerk Public Ci Co Ticket Template], message: "%{value} is not a valid inspector type", allow_nil: true }, if: :inspector_types_valid?


  def has_role?(role)
    roles&.include?(role.to_s)
  end

  #def has_inspector_type?(type)
  #  inspector_types&.include?(type.to_s)
  # end

  def admin?
    admin == 1 || has_role?("admin")
  end

  def inspector?
    %w[Electric Building Plumbing Gas Plumbing/Gas].any? { |r| roles&.include?(r) }
  end

  def staff_permit_reviewer?
    admin? || has_role?("admin") || has_role?("Manager") || inspector? || has_role?("Inspector") || has_role?("inspector")
  end

  def inspector_permit_models
    models = []
    models << Electric if has_role?("Electric") || has_role?("electric")
    models << Building if has_role?("Building") || has_role?("building")
    models << Plumbing if %w[Plumbing plumbing Gas gas Plumbing/Gas].any? { |role| has_role?(role) }
    if models.empty? && (has_role?("Inspector") || has_role?("inspector"))
      models = [Electric, Building, Plumbing]
    end
    models
  end

  def manager?
    has_role?("Manager")
  end

  def contractor?
    has_role?("Online")
  end

  def work_start_hour
    if has_attribute?(:work_start_hour) && self[:work_start_hour].present?
      self[:work_start_hour]
    else
      Appsetting.first&.work_start_hour || 9
    end
  end

  def work_end_hour
    if has_attribute?(:work_end_hour) && self[:work_end_hour].present?
      self[:work_end_hour]
    else
      Appsetting.first&.work_end_hour || 17
    end
  end

  def work_days
    if has_attribute?(:work_days) && self[:work_days].present?
      self[:work_days]
    else
      Appsetting.first&.work_days || "1,2,3,4,5"
    end
  end

  def slot_duration_minutes
    if has_attribute?(:slot_duration_minutes) && self[:slot_duration_minutes].present?
      self[:slot_duration_minutes]
    else
      Appsetting.first&.slot_duration_minutes || 30
    end
  end

  def work_days_array
    work_days.split(',').map(&:to_i)
  end

  # roles is a YAML array (Clerk, Manager, Electric, …), not a role column.
  ROLE_ALIASES = {
    "admin" => %w[admin],
    "manager" => %w[Manager],
    "clerk" => %w[Clerk],
    "inspector" => %w[Electric Building Plumbing Gas Plumbing/Gas],
    "online" => %w[Online]
  }.freeze

  def self.with_roles(*names)
    names = names.flatten.compact.map(&:to_s)
    return none if names.empty?

    likes = []
    binds = []
    names.each do |name|
      [name, name.capitalize, name.titleize].uniq.each do |form|
        likes << "roles LIKE ?"
        binds << "%- #{sanitize_sql_like(form)}%"
      end
    end

    rel = where(likes.join(" OR "), *binds)
    rel = rel.or(where(admin: 1)) if names.any? { |n| n.casecmp("admin").zero? }
    rel.distinct
  end

  def self.with_role_key(key)
    aliases = ROLE_ALIASES[key.to_s.downcase]
    aliases ? with_roles(*aliases) : with_roles(key)
  end

  def self.inspectors
    with_role_key(:inspector)
  end

  def assigned_permits
    AssignedPermitSet.new(self)
  end

  def assigned_permit_classes
    return [Electric, Building, Plumbing] if admin? || manager? || has_role?("Clerk")

    classes = []
    classes << Electric if has_role?("Electric")
    classes << Building if has_role?("Building")
    classes << Plumbing if has_role?("Plumbing") || has_role?("Gas") || has_role?("Plumbing/Gas")
    classes
  end

  def self.generate_ics_feed_token
    loop do
      token = SecureRandom.urlsafe_base64(32)
      break token unless exists?(ics_feed_token: token)
    end
  end

  def ics_feed_token_matches?(given)
    return false if ics_feed_token.blank? || given.blank?
    ActiveSupport::SecurityUtils.secure_compare(ics_feed_token, given.to_s)
  end

  def ensure_ics_feed_token!
    return ics_feed_token if ics_feed_token.present?

    rotate_ics_feed_token!
  end

  def rotate_ics_feed_token!
    update!(ics_feed_token: self.class.generate_ics_feed_token)
    ics_feed_token
  end

  private

  def assign_ics_feed_token
    return unless self.class.column_names.include?("ics_feed_token")
    self.ics_feed_token = self.class.generate_ics_feed_token if ics_feed_token.blank?
  end

  def roles_valid?
    roles.is_a?(Array) && roles.all? { |r| r.is_a?(String) }
  rescue JSON::ParserError
    false
  end

  #def inspector_types_valid?
  #  inspector_types.is_a?(Array) && inspector_types.all? { |t| t.is_a?(String) }
  #rescue JSON::ParserError
  #  false
  #end
end