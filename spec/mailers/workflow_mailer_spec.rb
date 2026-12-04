require 'rails_helper'

RSpec.describe WorkflowMailer, type: :mailer do
  let(:user) { create(:user) }
  let(:contractor) { create(:contractor) }
  let(:building) { create(:building) }

  describe '#permit_submitted' do
    let(:mail) { described_class.permit_submitted(building, user) }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.from).to be_present
      expect(mail.subject).to include('New')
      expect(mail.subject).to include('Submitted')
    end

    it 'renders the body' do
      expect(mail.body.encoded).to include('submitted')
    end
  end

  describe '#permit_under_review' do
    let(:mail) { described_class.permit_under_review(building, user) }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Under Review')
    end
  end

  describe '#permit_approved' do
    let(:mail) { described_class.permit_approved(building, user) }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Approved')
    end

    it 'renders the body with approval info' do
      expect(mail.body.encoded).to include('approved')
      expect(mail.body.encoded).to include('Congratulations')
    end
  end

  describe '#payment_required' do
    let(:mail) { described_class.payment_required(building, user) }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Payment Required')
    end
  end

  describe '#permit_issued' do
    let(:mail) { described_class.permit_issued(building, user) }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Issued')
    end

    it 'renders the body with issuance info' do
      expect(mail.body.encoded).to include('issued')
      expect(mail.body.encoded).to include('Ready')
    end
  end

  describe '#permit_rejected' do
    let(:mail) { described_class.permit_rejected(building, user, reason: 'Incomplete documentation') }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Rejected')
    end

    it 'renders the body with rejection reason' do
      expect(mail.body.encoded).to include('rejected')
      expect(mail.body.encoded).to include('Incomplete documentation')
    end
  end

  describe '#permit_expired' do
    let(:mail) { described_class.permit_expired(building, user) }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Expired')
    end
  end

  describe '#inspection_scheduled' do
    let(:mail) { described_class.inspection_scheduled(building, user, inspection_date: 1.week.from_now) }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Inspection Scheduled')
    end
  end

  describe '#inspection_completed' do
    let(:mail) { described_class.inspection_completed(building, user, inspection_result: 'passed') }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Inspection Completed')
    end
  end

  describe '#payment_received' do
    let(:mail) { described_class.payment_received(building, user, payment_amount: 500) }

    it 'renders the headers' do
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to include('Payment Received')
    end

    it 'renders the body with payment info' do
      expect(mail.body.encoded).to include('Thank you')
      expect(mail.body.encoded).to include('$500')
    end
  end
end
