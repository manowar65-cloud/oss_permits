require 'rails_helper'

RSpec.describe Miscreceipt, type: :model do
  describe 'attributes' do
    it 'has Permit, Name, Street attributes' do
      expect(Miscreceipt.new).to respond_to(:Permit, :Name, :Street_Name, :Description, :Fee, :Entry_Date, :Payment_Date, :Check_Number)
    end
  end
end