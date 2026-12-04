# FactoryBot configuration and helpers
# Provides additional factory methods and traits

# Create a helper method for creating users with specific roles
def create_user_with_role(role)
  create(:user, roles: [role])
end

def create_admin
  create(:user, :admin)
end

def create_inspector
  create(:user, :inspector)
end

def create_manager
  create(:user, :manager)
end

def create_contractor
  create(:user, :contractor)
end

# Helper for creating permits with associations
def create_permit_with_user(type = :building)
  user = create(:user)
  create(:permit, type, user: user)
end

# Helper for creating submitted permits
def create_submitted_permit(type = :building)
  create(:permit, type, :submitted)
end

# Helper for creating approved permits
def create_approved_permit(type = :building)
  create(:permit, type, :approved)
end