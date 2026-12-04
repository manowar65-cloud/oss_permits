class Ability
  include CanCan::Ability

  def initialize(user, contractor = nil)
    Rails.logger.debug "Ability.initialize - user.class: #{user.class}, user: #{user.inspect}, contractor.class: #{contractor.class}, contractor: #{contractor.inspect}"
    user ||= User.new

    # Admin users have full access to everything
    if user && user.respond_to?(:admin?) && user.admin?
      Rails.logger.debug "ADMIN USER DETECTED: #{user.email} - granting full permissions"
      can :manage, :all
      can :manage_roles, User
      can :delete, :all
      return  # Exit early for admin users - they can do everything
    end

    if contractor.present?
      user = contractor
    end

    # Contractor lookup logic
    if user.is_a?(Contractor)
      @current_contractor = user
    elsif user.present? && user.respond_to?(:email) && user.email.present?
      @current_contractor = Contractor.where("LOWER(Email) = ?", user.email.downcase).first
    else
      @current_contractor = contractor
    end

    # Contractor lookup
    # Rails.logger.debug "Ability initialize - contractor found: #{@current_contractor.present?}" rescue nil

    # Admin users have full access to everything
    if user && user.respond_to?(:admin?) && user.admin?
      Rails.logger.debug "ADMIN USER DETECTED: #{user.email} - granting full permissions"
      can :manage, :all
      can :manage_roles, User
      can :delete, :all
      return  # Exit early for admin users - they can do everything
    end

    # Non-admin user permissions - inspectors can only edit their specialty
    # These general permissions are overridden by specific role permissions below

    # Legacy admin role check (should not be reached due to early return above)
    # if user.has_role?('admin')
    #   can :manage, :all
    #   can :manage_roles, User
    #   can :delete, :all
    # end

    # Manager: Can edit all permits/documents, but only admin can delete
    if user.is_a?(User) && user.has_role?('Manager')
      can :read, :all
      can :create, :all
      can :update, :all
      can :edit, :all
      can [:deactivate, :reactivate], Certinspection
      can :manage, Appsetting
      can :manage_roles, User # Custom ability for role assignment
      can :edit, User
      # Managers CANNOT delete - only admin can
      cannot :delete, :all
    end

    # Inspections - inspectors can manage (Electric, Building, Plumbing/Gas, or Manager)
    can :manage, Inspection if user.is_a?(User) && (
      user.has_role?("Electric") || user.has_role?("Building") || user.has_role?("Plumbing") ||
      user.has_role?("Gas") || user.has_role?("Plumbing/Gas") || user.has_role?("Manager") ||
      user.has_role?("Clerk")
    )

    # COFOs - all staff can read
    can :read, Cofo

    # Certificates - inspectors only
    can :read, Certinspection if user.is_a?(User) && user.has_role?('Inspector')

       # Inspectors (Electric, Building, Plumbing/Gas)
        # Can view all permits, manage their respective permits, and manage Doctype
          if user.is_a?(User) && user.has_role?('Electric') && !user.has_role?('Manager')
           can :read, [Electric, Building, Plumbing, Contractor, Document, Inspection, Attachment, Doctype, Cofo, Certinspection, Assessor, Ticket]
           can :manage, Electric
           can :manage, Doctype
           can :manage, Contractor
           can :manage, Inspection
           can :manage, Attachment
           can :manage, Payment if user.is_a?(User)
            can :manage, [ Document, Inspection, Attachment], Inspector: user.name
            cannot :edit, Building
            cannot :edit, Plumbing
            cannot :edit, User
           cannot :update, Electric do |permit| permit.Approval == true end
           cannot :delete, :all unless user.respond_to?(:admin?) && user.admin?
        end

          if user.is_a?(User) && user.has_role?('Building') && !user.has_role?('Manager')
           can :read, [Electric, Building, Plumbing, Contractor, Document, Inspection, Attachment, Doctype, Cofo, Certinspection, Assessor, Ticket]
           can :manage, Building
           can :manage, Doctype
           can :manage, Contractor
           can :manage, Inspection
           can :manage, Attachment
           can :manage, Payment if user.is_a?(User)
            can :manage, [ Document, Inspection, Attachment], Inspector: user.name
            can [:deactivate, :reactivate], Certinspection
            cannot :edit, Electric
            cannot :edit, Plumbing
            cannot :edit, User
           cannot :update, Building do |permit| permit.Approval == true end
            cannot :delete, :all unless user.respond_to?(:admin?) && user.admin?
        end

          if user.is_a?(User) && user.has_role?('Plumbing') && !user.has_role?('Manager')
           can :read, [Electric, Building, Plumbing, Contractor, Document,Inspection, Attachment, Doctype, Cofo, Certinspection, Assessor, Ticket]
           can :manage, Plumbing
           can :manage, Doctype
           can :manage, Contractor
           can :manage, Inspection
           can :manage, Attachment
           can :manage, Payment if user.is_a?(User)
            can :manage, [ Document, Inspection, Attachment], Inspector: user.name
            cannot :edit, Electric
            cannot :edit, Building
            cannot :edit, User
           cannot :update, Plumbing do |permit| permit.Approval == true end
           cannot :delete, :all unless user.respond_to?(:admin?) && user.admin?
        end

         if user.is_a?(User) && user.has_role?('Gas') && !user.has_role?('Manager')
           can :read, [Electric, Building, Plumbing, Contractor, Document,Inspection, Attachment, Doctype, Cofo, Certinspection, Assessor, Ticket]
           can :manage, Plumbing
           can :manage, Doctype
           can :manage, Contractor
           can :manage, Inspection
           can :manage, Attachment
           can :manage, Payment if user.is_a?(User)
            can :manage, [ Document, Inspection, Attachment], Inspector: user.name
            cannot :edit, Electric
            cannot :edit, Building
            cannot :edit, User
           cannot :update, Plumbing do |permit| permit.Approval == true end
            cannot :delete, :all unless user.respond_to?(:admin?) && user.admin?
        end

          # Legacy support for combined Plumbing/Gas role
          if user.is_a?(User) && user.has_role?('Plumbing/Gas') && !user.has_role?('Manager')
           can :read, [Electric, Building, Plumbing, Contractor, Document,Inspection, Attachment, Doctype, Cofo, Certinspection, Assessor, Ticket]
           can :manage, Plumbing
           can :manage, Doctype
           can :manage, Contractor
           can :manage, Inspection
           can :manage, Attachment
           can :manage, Payment if user.is_a?(User)
           can :manage, [ Document, Inspection, Attachment], Inspector: user.name
            cannot :edit, Electric
            cannot :edit, Building
            cannot :edit, User
           cannot :update, Plumbing do |permit| permit.Approval == true end
            cannot :delete, :all unless user.respond_to?(:admin?) && user.admin?
        end

    if user.is_a?(User) && (user.inspector? || user.has_role?("Clerk") || user.has_role?("Manager"))
      can [:create, :update], [Document, Ticket, Doctype]
    end

         # Contractor: Can read permits, create/edit own permits, read inspections/documents attached to their permits, no access to admin/user/inspection/template/document unless attached to their permits
         Rails.logger.debug "Ability - Contractor section check: user.class=#{user.class}, user.is_a?(User)=#{user.is_a?(User)}, has_role?='Online'=#{user.is_a?(User) ? user.has_role?('Online') : 'N/A'}, @current_contractor.present?=#{@current_contractor.present?}, @current_contractor.LicenseClass=#{@current_contractor&.LicenseClass}"
           if (user.is_a?(User) && user.has_role?('Online')) || @current_contractor.present?
         can :read, [Electric, Building, Plumbing, Contractor, Cofo,Certinspection,Document, Assessor]
         cannot :read, [User, Appsetting, Role, Inspection, Ticket, Doctype, Attachment]
         cannot :edit, User unless (user.respond_to?(:admin?) && user.admin?) || (user.is_a?(User) && user.has_role?('Manager'))

         # Grant workflow read access for contractors
         can :read, Workflow
         can :dashboard, Workflow

         # Read inspections and documents attached to their own permits
         can :read, Inspection, Permit: @current_contractor&.firm_permits&.pluck(:Permit)
         #can :read, Document, Permit: @current_contractor&.firm_permits&.pluck(:Permit)
          can :read, Attachment, attachable_id: @current_contractor&.firm_permits&.pluck(:id), attachable_type: ['Electric', 'Building', 'Plumbing']



        # Create/edit permits based on LicenseClass (with nil checks)
        if @current_contractor.present?
          # Contractors with online access can read all permits
          can :read, Electric
          can :read, Building
          can :read, Plumbing

          Rails.logger.debug "Ability - Contractor permissions: LicenseClass='#{@current_contractor.LicenseClass}', can create Electric? #{['A', 'AA', 'E', 'EE', 'JR', 'MR', 'C', 'D'].map(&:upcase).include?(@current_contractor.LicenseClass&.upcase)}"
          if @current_contractor.pulls_electric?
            Rails.logger.debug "Ability - Granting Electric create permissions to contractor"
            can :create, Electric
          elsif @current_contractor.pulls_building?
            can :create, Building
          elsif @current_contractor.pulls_plumbing?
            can :create, Plumbing
          end

          # Debug: Check what permissions are granted
          Rails.logger.debug "Ability - Electric create permission granted: #{can?(:create, Electric)}"

            # Allow editing/updating permits with matching license numbers (only in draft, submitted, or request_info states)
              if @current_contractor.LicenseNumber.present? && @current_contractor.LicenseClass.present?
                can [:edit, :update], Electric do |permit|
                  contractor_owns_permit = @current_contractor.firm_permits.where(id: permit.id).exists? || @current_contractor.licensee_permits.where(id: permit.id).exists?
                  class_allowed = ['A', 'AA', 'E', 'EE', 'JR', 'MR', 'C', 'D', 'ELECTRIC', 'MASTER ELECTRICIAN', 'JOURNEYMAN ELECTRICIAN'].map(&:upcase).include?(@current_contractor.LicenseClass&.upcase)
                  status_allowed = [0, 1, 3].include?(permit.status)
                  contractor_owns_permit && class_allowed && status_allowed
                end
                can [:edit, :update], Building do |permit|
                  permit.Contractor_License == @current_contractor.LicenseNumber &&
                  @current_contractor.pulls_building? &&
                  [0, 1, 3].include?(permit.status)
                end
                can [:edit, :update], Plumbing do |permit|
                  permit.Plumber_License_Number == @current_contractor.LicenseNumber &&
                  @current_contractor.pulls_plumbing? &&
                  [0, 1, 3].include?(permit.status)
                end

              # Allow contractors to view and manage attachments on their own permits
              can :read, Attachment do |attachment|
                if attachment.attachable_type.in?(['Electric', 'Building', 'Plumbing'])
                  permit = attachment.attachable
                  permit && (
                     (permit.is_a?(Electric) && (permit.License_Number == @current_contractor.LicenseNumber || permit.License_Number_Two == @current_contractor.LicenseNumber)) ||
                    (permit.is_a?(Building) && permit.Contractor_License == @current_contractor.LicenseNumber && @current_contractor.pulls_building?) ||
                    (permit.is_a?(Plumbing) && permit.Plumber_License_Number == @current_contractor.LicenseNumber && permit.Plumber_License_Type == @current_contractor.LicenseClass)
                  )
                end
              end

              can [:create, :read, :receipt], Payment do |payment|
                record = payment.paymentable
                next false unless record

                license = @current_contractor.LicenseNumber.to_s
                same = ->(value) { value.to_s == license || (value.to_s.match?(/\A\d+\z/) && license.match?(/\A\d+\z/) && value.to_i == license.to_i) }
                owns =
                  (record.is_a?(Electric) && (same.call(record.License_Number) || same.call(record.License_Number_Two))) ||
                  (record.is_a?(Building) && same.call(record.Contractor_License)) ||
                  (record.is_a?(Plumbing) && same.call(record.Plumber_License_Number))
                due = record.respond_to?(:payment_required?) ? record.payment_required? : record.read_attribute(:status).to_i == 8
                owns && (payment.new_record? ? due : true)
              end

               # Allow contractors to create attachments on their own permits (in draft, submitted, or request_info states)
               can :create, Attachment do |attachment|
                 if attachment.attachable_type.in?(['Electric', 'Building', 'Plumbing'])
                   permit = attachment.attachable
                   permit && (
                     (permit.is_a?(Electric) && (permit.License_Number == @current_contractor.LicenseNumber || permit.License_Number_Two == @current_contractor.LicenseNumber) && [0, 1, 3].include?(permit.status)) ||
                     (permit.is_a?(Building) && permit.Contractor_License == @current_contractor.LicenseNumber && @current_contractor.pulls_building? && [0, 1, 3].include?(permit.status)) ||
                     (permit.is_a?(Plumbing) && permit.Plumber_License_Number == @current_contractor.LicenseNumber && permit.Plumber_License_Type == @current_contractor.LicenseClass && [0, 1, 3].include?(permit.status))
                   )
                 end
               end
            end
        end



        cannot :delete, :all unless user.respond_to?(:admin?) && user.admin?
      end

      # Public: Can view all permits, cannot edit/delete
      if user.is_a?(User) && user.has_role?('Public')
       can :read, [Electric, Building, Plumbing, Contractor, Cofo, Certinspection]
       cannot :read, [User, Inspection, Ticket, Document, Doctype]
         cannot :edit, :all
         cannot :edit, User
         cannot :delete, :all unless user.respond_to?(:admin?) && user.admin?
      end

      # Clerk: Can edit permits, add tickets, edit Cofo/Certinspection
       if user.is_a?(User) && user.has_role?('Clerk')
        can :read, :all
          can :manage, [Electric, Building, Plumbing, Ticket, Cofo, Certinspection, Contractor, Document, Attachment, Assessor, Payment, Inspection]
          can [:deactivate, :reactivate], Certinspection
          cannot :edit, User
          cannot :delete, :all unless user.respond_to?(:admin?) && user.admin?
       end

    # Additional roles (retained from original)
if user.is_a?(User) && user.has_role?('Template')
  can [:read, :create, :update], Doctype   # allow everything except delete
  cannot :destroy, Doctype                 # explicitly block deletion
  cannot :delete,  Doctype                 # also block turbo_method: :delete
end

if user.is_a?(User) && user.has_role?('Ticket')
  can [:read, :create, :update], Ticket
  cannot :destroy, Ticket
  cannot :delete,  Ticket
end

if user.is_a?(User) && user.has_role?('Ci')
  can [:read, :create, :update, :deactivate, :reactivate], Certinspection
  cannot :destroy, Certinspection
  cannot :delete,  Certinspection
end

if user.is_a?(User) && user.has_role?('Co')
  can [:read, :create, :update], Cofo
  cannot :destroy, Cofo
  cannot :delete,  Cofo
end
    end
  end