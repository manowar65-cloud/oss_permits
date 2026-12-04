# spec/models/department_spec.rb
require 'spec_helper'

RSpec.describe Department, type: :model do
  it "has a valid factory" do
    department = create(:department)
    expect(department).to be_valid
  end
end
