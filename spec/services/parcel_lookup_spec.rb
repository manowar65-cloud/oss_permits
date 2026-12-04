require "rails_helper"

RSpec.describe ParcelLookup do
  describe ".account_no" do
    it "finds a unique assessor by house number and street" do
      parcel = create(:assessor, ACCOUNT_NO: "048-077", STREET_NUMBER: "00489", STREET_NAME: "LOWELL ST")
      expect(described_class.account_no(street_number: 489, street: "Lowell St.")).to eq(parcel.ACCOUNT_NO.to_s.strip)
    end

    it "returns nil when more than one parcel matches" do
      create(:assessor, ACCOUNT_NO: "A-1", STREET_NUMBER: "10", STREET_NAME: "MAIN ST", CONDO_UNIT: "1")
      create(:assessor, ACCOUNT_NO: "A-2", STREET_NUMBER: "10", STREET_NAME: "MAIN ST", CONDO_UNIT: "2")
      expect(described_class.account_no(street_number: 10, street: "MAIN ST")).to be_nil
    end
  end
end
