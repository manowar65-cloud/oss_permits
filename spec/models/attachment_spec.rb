require 'rails_helper'

RSpec.describe Attachment, type: :model do
  let(:attachment) { create(:attachment) }

  describe 'validations' do
    it 'is valid with default factory' do
      expect(attachment).to be_valid
    end

    it 'has an attached file' do
      expect(attachment.data).to be_attached
    end

    it 'has correct content type' do
      expect(attachment.data.content_type).to eq('text/plain')
    end

    it 'has a filename' do
      expect(attachment.data.filename.to_s).to eq('test.txt')
    end
  end

  describe 'associations' do
    it { should belong_to(:attachable).optional }
  end

  describe 'polymorphic associations' do
    it 'can be attached to different models' do
      building = create(:building)
      attachment = create(:attachment, attachable: building)

      expect(attachment.attachable).to eq(building)
      expect(attachment.attachable_type).to eq('Building')
      expect(attachment.attachable_id).to eq(building.id)
    end
  end

  describe 'file attachment' do
    it 'can attach a file' do
      temp_file = Tempfile.new(['test', '.pdf'])
      temp_file.write("Test PDF content")
      temp_file.rewind

      attachment.data.attach(
        io: temp_file,
        filename: 'test.pdf',
        content_type: 'application/pdf'
      )

      expect(attachment.data).to be_attached
      expect(attachment.data.content_type).to eq('application/pdf')

      temp_file.close
      temp_file.unlink
    end
  end
end
