require 'rails_helper'

RSpec.describe Appsetting, type: :model do
  let(:appsetting) { create(:appsetting) }

  describe 'validations' do
    it 'is valid with default factory' do
      expect(appsetting).to be_valid
    end

    context 'logo attachment validations' do
      it 'allows appsetting without logo' do
        expect(appsetting).to be_valid
      end

      it 'has logo validation logic' do
        # Test that the model has logo validation defined
        expect(Appsetting.validators_on(:logo)).not_to be_empty
      end
    end
  end

  describe 'associations' do
    it { should have_one_attached(:logo) }
  end

  describe 'callbacks' do
    describe '#limit_filename_length' do
      it 'only runs when logo is attached' do
        appsetting = build(:appsetting)
        # Without logo attachment, callback should not run
        expect(appsetting.send(:limit_filename_length)).to be_nil
      end

      it 'has filename length limiting method' do
        appsetting = build(:appsetting)
        # Test that the private method exists
        expect(appsetting.respond_to?(:limit_filename_length, true)).to be true
      end
    end
  end

  describe 'attributes' do
    it 'has CityName' do
      expect(appsetting.CityName).to be_present
    end

    it 'has TemplateFolder' do
      expect(appsetting.TemplateFolder).to be_present
    end

    it 'has ViolationFolder' do
      expect(appsetting.ViolationFolder).to be_present
    end

    it 'has DocFolder' do
      expect(appsetting.DocFolder).to be_present
    end

    it 'has PlansFolder' do
      expect(appsetting.PlansFolder).to be_present
    end

    it 'has PlanCommand' do
      expect(appsetting.PlanCommand).to be_present
    end

    it 'has BuildingCMultiplier' do
      expect(appsetting.BuildingCMultiplier).to be_present
    end

    it 'has BuildingRMultiplier' do
      expect(appsetting.BuildingRMultiplier).to be_present
    end

    it 'has BuildingRMinimum' do
      expect(appsetting.BuildingRMinimum).to be_present
    end

    it 'has ElectricMultiplier' do
      expect(appsetting.ElectricMultiplier).to be_present
    end

    it 'has ElectricCMinimum' do
      expect(appsetting.ElectricCMinimum).to be_present
    end

    it 'has ElectricRMinimum' do
      expect(appsetting.ElectricRMinimum).to be_present
    end

    it 'has PlumbingCMinimum' do
      expect(appsetting.PlumbingCMinimum).to be_present
    end

    it 'has PlumbingMultiplier' do
      expect(appsetting.PlumbingMultiplier).to be_present
    end

    it 'has PlumbingRMinimum' do
      expect(appsetting.PlumbingRMinimum).to be_present
    end

    it 'has GasCMinimum' do
      expect(appsetting.GasCMinimum).to be_present
    end

    it 'has GasMultiplier' do
      expect(appsetting.GasMultiplier).to be_present
    end

    it 'has GasRMinimum' do
      expect(appsetting.GasRMinimum).to be_present
    end

    it 'has FireCMinimum' do
      expect(appsetting.FireCMinimum).to be_present
    end

    it 'has FireMultiplier' do
      expect(appsetting.FireMultiplier).to be_present
    end

    it 'has FireRMinimum' do
      expect(appsetting.FireRMinimum).to be_present
    end

    it 'has Util_Email' do
      expect(appsetting.Util_Email).to be_present
    end

    it 'has Util_Email_CC' do
      expect(appsetting.Util_Email_CC).to be_present
    end

    it 'has address' do
      expect(appsetting.address).to be_present
    end

    it 'has city' do
      expect(appsetting.city).to be_present
    end

    it 'has state' do
      expect(appsetting.state).to be_present
    end

    it 'has zip_code' do
      expect(appsetting.zip_code).to be_present
    end
  end

  describe 'database integration' do
    it 'can be created and saved' do
      expect(appsetting).to be_persisted
      expect(appsetting.CityName).not_to be_nil
      expect(appsetting.TemplateFolder).not_to be_nil
    end

    it 'has all configuration attributes' do
      expect(appsetting.CityName).to be_present
      expect(appsetting.TemplateFolder).to be_present
      expect(appsetting.ViolationFolder).to be_present
      expect(appsetting.DocFolder).to be_present
      expect(appsetting.PlansFolder).to be_present
    end
  end

  describe 'ActiveStorage integration' do
    it 'supports logo attachment' do
      expect(appsetting.logo).to be_an_instance_of(ActiveStorage::Attached::One)
    end

    it 'can attach logo' do
      appsetting.logo.attach(io: StringIO.new('test'), filename: 'test.png', content_type: 'image/png')
      expect(appsetting.logo).to be_attached
    end

    it 'can detach logo' do
      appsetting.logo.attach(io: StringIO.new('test'), filename: 'test.png', content_type: 'image/png')
      appsetting.logo.detach
      expect(appsetting.logo).not_to be_attached
    end
  end

  describe 'configuration values' do
    it 'has numeric multipliers' do
      expect(appsetting.BuildingCMultiplier).to be_a(Numeric)
      expect(appsetting.ElectricMultiplier).to be_a(Numeric)
      expect(appsetting.PlumbingMultiplier).to be_a(Numeric)
    end

    it 'has numeric minimums' do
      expect(appsetting.BuildingRMinimum).to be_a(Numeric)
      expect(appsetting.ElectricCMinimum).to be_a(Numeric)
      expect(appsetting.PlumbingRMinimum).to be_a(Numeric)
    end

    it 'has email addresses' do
      expect(appsetting.Util_Email).to match(URI::MailTo::EMAIL_REGEXP)
      expect(appsetting.Util_Email_CC).to match(URI::MailTo::EMAIL_REGEXP)
    end

    it 'has address components' do
      expect(appsetting.address).to be_present
      expect(appsetting.city).to be_present
      expect(appsetting.state).to be_present
      expect(appsetting.zip_code).to be_present
    end
  end
end