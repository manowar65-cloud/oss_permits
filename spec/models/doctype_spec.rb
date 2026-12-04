# spec/models/doctype_spec.rb
require 'rails_helper'

RSpec.describe Doctype, type: :model do
  let(:doctype) { create(:doctype) }

  describe 'factory' do
    it 'has a valid factory' do
      expect(doctype).to be_valid
    end

    it 'generates unique Documents' do
      doctype1 = create(:doctype)
      doctype2 = create(:doctype)

      expect(doctype1.Document).not_to eq(doctype2.Document)
    end
  end

  describe 'attributes' do
    it 'has Document attribute' do
      expect(doctype).to respond_to(:Document)
      expect(doctype.Document).to be_present
    end

    it 'has Body attribute' do
      expect(doctype).to respond_to(:Body)
      expect(doctype.Body).to be_present
    end
  end

  describe 'database persistence' do
    it 'can be saved to database' do
      expect { doctype }.to change(Doctype, :count).by(1)
    end

    it 'can be retrieved from database' do
      saved_doctype = Doctype.find(doctype.id)
      expect(saved_doctype).to eq(doctype)
    end

    it 'can be updated' do
      new_document = "Updated Document Type"
      doctype.update(Document: new_document)
      expect(doctype.reload.Document).to eq(new_document)
    end

    it 'can be destroyed' do
      doctype_id = doctype.id
      doctype.destroy
      expect(Doctype.find_by(id: doctype_id)).to be_nil
    end
  end

  describe 'data integrity' do
    it 'allows nil values for optional attributes' do
      doctype = Doctype.new(Document: "Test Type", Body: nil)
      expect(doctype.Document).to eq("Test Type")
      expect(doctype.Body).to be_nil
    end

    it 'handles empty strings appropriately' do
      doctype = Doctype.new(Document: "", Body: "")
      expect(doctype.Document).to eq("")
      expect(doctype.Body).to eq("")
    end
  end

  describe 'ActiveRecord inheritance' do
    it 'inherits from ActiveRecord::Base' do
      expect(Doctype.superclass).to eq(ActiveRecord::Base)
    end

    it 'responds to ActiveRecord methods' do
      expect(doctype).to respond_to(:save)
      expect(doctype).to respond_to(:update)
      expect(doctype).to respond_to(:destroy)
      expect(doctype).to respond_to(:reload)
    end
  end

  describe 'potential future validations' do
    context 'when Document validation might be added' do
      it 'currently allows blank Document' do
        doctype = build(:doctype, Document: "")
        expect(doctype.Document).to eq("")
        # This test documents current behavior - can be updated when validations are added
      end

      it 'currently allows nil Document' do
        doctype = build(:doctype, Document: nil)
        expect(doctype.Document).to be_nil
        # This test documents current behavior - can be updated when validations are added
      end
    end

    context 'when uniqueness validation might be added' do
      it 'currently allows duplicate Documents' do
        create(:doctype, Document: "Duplicate Document")
        duplicate = build(:doctype, Document: "Duplicate Document")
        expect(duplicate.Document).to eq("Duplicate Document")
        # This test documents current behavior - can be updated when validations are added
      end
    end
  end

  describe 'query methods' do
    let!(:doctype1) { create(:doctype, Document: "Type A") }
    let!(:doctype2) { create(:doctype, Document: "Type B") }

    it 'can query by Document name' do
      results = Doctype.where(Document: "Type A")
      expect(results).to include(doctype1)
      expect(results).not_to include(doctype2)
    end

    it 'can order by Document' do
      results = Doctype.order(:Document)
      expect(results.first.Document).to be_present
    end

    it 'can search by Body content' do
      results = Doctype.where("Body LIKE ?", "%Description%")
      expect(results).to include(doctype1, doctype2)
    end
  end
end