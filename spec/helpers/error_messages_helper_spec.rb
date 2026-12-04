require 'spec_helper'

RSpec.describe ErrorMessagesHelper do
  describe '#error_messages_for' do
    context 'with object with errors' do
      it 'returns error messages html' do
        user = build(:user)
        user.errors.add(:name, "can't be blank")
        
        html = helper.error_messages_for(user)
        
        expect(html).to include('Invalid Fields')
        expect(html).to include("Name can")
      end
    end

    context 'with object without errors' do
      it 'returns nil' do
        user = build(:user)
        
        html = helper.error_messages_for(user)
        
        expect(html).to be_nil
      end
    end

    context 'with custom header_message' do
      it 'uses custom header' do
        user = build(:user)
        user.errors.add(:name, "can't be blank")
        
        html = helper.error_messages_for(user, header_message: 'Custom Header')
        
        expect(html).to include('Custom Header')
      end
    end
  end
end
