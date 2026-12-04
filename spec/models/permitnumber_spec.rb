require 'rails_helper'

RSpec.describe Permitnumber, type: :model do
  let(:permitnumber) { create(:permitnumber) }

  describe 'validations' do
    it 'is valid with default factory' do
      expect(permitnumber).to be_valid
    end
  end

  describe 'attributes' do
    it 'has appnumber' do
      expect(permitnumber.appnumber).to be_a(Integer)
    end

    it 'has buildingnumber' do
      expect(permitnumber.buildingnumber).to be_a(Integer)
    end

    it 'has electricnumber' do
      expect(permitnumber.electricnumber).to be_a(Integer)
    end

    it 'has plumbingnumber' do
      expect(permitnumber.plumbingnumber).to be_a(Integer)
    end

    it 'has gasnumber' do
      expect(permitnumber.gasnumber).to be_a(Integer)
    end

    it 'has year' do
      expect(permitnumber.year).to be_a(String)
    end

    it 'has id' do
      expect(permitnumber.id).to be_present
    end
  end

  describe 'database integration' do
    it 'can be created and saved' do
      expect(permitnumber).to be_persisted
    end

    it 'can be updated' do
      original_value = permitnumber.appnumber
      permitnumber.update(appnumber: original_value + 1)
      expect(permitnumber.reload.appnumber).to eq(original_value + 1)
    end

    it 'can be destroyed' do
      permitnumber.destroy
      expect { Permitnumber.find(permitnumber.id) }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end
end
