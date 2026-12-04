require "rails_helper"

RSpec.describe ProcessPaidPermitsJob, type: :job do
  it "advances a permit that has a completed payment" do
    permit = create(:electric, status: 8, Approval: true, Fee: 50)
    create(:payment, paymentable: permit, amount: 50, status: :completed, user: create(:user))
    expect(described_class.perform_now).to eq(1)
    expect(permit.reload.read_status).to eq(10)
  end

  it "does nothing when there are no stuck permits" do
    expect(described_class.perform_now).to eq(0)
  end
end
