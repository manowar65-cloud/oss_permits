# spec/models/issue_spec.rb
require 'spec_helper'

RSpec.describe Issue, type: :model do
  it "has a valid factory" do
    issue = create(:issue)
    expect(issue).to be_valid
  end
end
