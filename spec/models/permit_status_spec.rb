require 'rails_helper'

RSpec.describe PermitStatus, type: :model do
  let(:permit_status) { create(:permit_status) }

  describe 'validations' do
    it 'is valid with default factory' do
      expect(permit_status).to be_valid
    end

    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:sort_order) }
  end

  describe 'associations' do
    it { should have_many(:workflow_steps).dependent(:destroy) }
    it { should have_many(:workflows).through(:workflow_steps) }
  end

  describe 'scopes' do
    let!(:active_status) { create(:permit_status, name: "active_#{SecureRandom.hex(4)}", is_active: true) }
    let!(:inactive_status) { create(:permit_status, name: "inactive_#{SecureRandom.hex(4)}", is_active: false) }

    describe '.active' do
      it 'returns only active statuses' do
        expect(PermitStatus.active).to include(active_status)
        expect(PermitStatus.active).not_to include(inactive_status)
      end
    end

    describe '.ordered' do
      let!(:status1) { create(:permit_status, name: "ordered_1_#{SecureRandom.hex(4)}", sort_order: 1) }
      let!(:status2) { create(:permit_status, name: "ordered_2_#{SecureRandom.hex(4)}", sort_order: 2) }

      it 'returns statuses ordered by sort_order' do
        ordered = PermitStatus.ordered.where(id: [status1.id, status2.id]).pluck(:sort_order)
        expect(ordered).to eq([1, 2])
      end
    end
  end

  describe 'instance methods' do
    describe '#to_sym' do
      it 'returns name as symbol' do
        status = create(:permit_status, name: 'under_review')
        expect(status.to_sym).to eq(:under_review)
      end
    end

    describe '#display_name' do
      it 'returns titleized name' do
        status = create(:permit_status, name: 'under_review')
        expect(status.display_name).to eq('Under Review')
      end
    end

    describe '#final_status?' do
      it 'returns true for final statuses' do
        expect(create(:permit_status, name: 'issued').final_status?).to be true
        expect(create(:permit_status, name: 'rejected').final_status?).to be true
        expect(create(:permit_status, name: 'expired').final_status?).to be true
      end

      it 'returns false for non-final statuses' do
        expect(create(:permit_status, name: 'draft').final_status?).to be false
        expect(create(:permit_status, name: 'submitted').final_status?).to be false
      end
    end

    describe '#initial_status?' do
      it 'returns true for first status' do
        status = create(:permit_status, sort_order: 1)
        expect(status.initial_status?).to be true
      end

      it 'returns false for non-first status' do
        status = create(:permit_status, sort_order: 5)
        expect(status.initial_status?).to be false
      end
    end
  end

  describe 'class methods' do
    describe '.seed_default_statuses' do
      it 'creates default statuses' do
        expect { PermitStatus.seed_default_statuses }.not_to raise_error
        expect(PermitStatus.find_by(name: 'draft')).to be_present
        expect(PermitStatus.find_by(name: 'submitted')).to be_present
        expect(PermitStatus.find_by(name: 'approved')).to be_present
        expect(PermitStatus.find_by(name: 'issued')).to be_present
      end

      it 'does not duplicate existing statuses' do
        PermitStatus.seed_default_statuses
        initial_count = PermitStatus.count
        PermitStatus.seed_default_statuses
        expect(PermitStatus.count).to eq(initial_count)
      end

      it 'creates all expected statuses' do
        PermitStatus.seed_default_statuses
        expected_names = ['draft', 'submitted', 'under_review', 'request_info', 
                         'pending_inspection', 'inspection_scheduled', 'inspection_completed',
                         'pending_approval', 'approved', 'payment_required', 'paid',
                         'issued', 'rejected', 'expired']
        expected_names.each do |name|
          expect(PermitStatus.find_by(name: name)).to be_present, "Expected #{name} to be present"
        end
      end
    end
  end
end
