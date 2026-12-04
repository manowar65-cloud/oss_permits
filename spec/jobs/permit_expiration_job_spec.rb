require "rails_helper"

RSpec.describe PermitExpirationJob, type: :job do
  let!(:setting) do
    record = Appsetting.first || create(:appsetting)
    record.update!(
      AutoTransitionEnabled: true,
      PaymentExpirationDays: 30,
      ActivityWindowDays: 60
    )
    record
  end

  def unpaid_due
    create(
      :electric,
      Permit: "APP#{rand(1000..9999)}",
      status: 8,
      approved_at: 40.days.ago,
      is_ongoing: false,
      Fee: 50
    )
  end

  it "does not expire unpaid permits when auto transition is off" do
    setting.update!(AutoTransitionEnabled: false)
    permit = unpaid_due
    described_class.perform_now
    expect(permit.reload.status).to eq(8)
  end

  it "expires a payment-required permit whose approval window has passed" do
    permit = unpaid_due
    described_class.perform_now
    expect(permit.reload.status).to eq(13)
    expect(permit).to be_expired
  end

  it "expires an issued permit past expires_at" do
    permit = create(
      :electric,
      Permit: "E#{rand(1000..9999)}",
      status: 10,
      issued_at: 90.days.ago,
      is_ongoing: false
    )
    permit.update_column(:expires_at, 1.day.ago)
    described_class.perform_now
    expect(permit.reload.status).to eq(13)
  end

  it "does not expire a recently approved payment-required permit" do
    permit = create(
      :electric,
      Permit: "APP#{rand(1000..9999)}",
      status: 8,
      approved_at: 2.days.ago,
      is_ongoing: false
    )
    described_class.perform_now
    expect(permit.reload.status).to eq(8)
  end
end
