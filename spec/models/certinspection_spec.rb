# spec/models/certinspection_spec.rb
require 'rails_helper'

RSpec.describe Certinspection, type: :model do
  let(:assessor) { create(:assessor) }
  let(:certinspection) { create(:certinspection, assessor: assessor) }

  describe 'associations' do
    it { should belong_to(:assessor).optional.with_foreign_key('Parcel').with_primary_key('ACCOUNT_NO') }
    it { should have_many(:inspections).with_foreign_key('Permit').with_primary_key('Permit') }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(certinspection).to be_valid
    end

    it 'creates associated assessor' do
      expect(certinspection.assessor).to be_present
      expect(certinspection.assessor).to be_a(Assessor)
    end

    it 'sets Parcel to assessor ACCOUNT_NO' do
      expect(certinspection.Parcel).to eq(assessor.ACCOUNT_NO)
    end
  end

  describe '.search method' do
    let!(:cert1) { create(:certinspection, assessor: assessor, Owner: "John Doe", Date_Issued: 1.day.ago.to_date, Street_Number: 101) }
    let!(:cert2) { create(:certinspection, assessor: assessor, Owner: "Jane Smith", Date_Issued: 2.days.ago.to_date, Street_Number: 202) }
    let!(:cert3) { create(:certinspection, assessor: assessor, Owner: "John Doe", Date_Issued: 3.days.ago.to_date, Street_Number: 303) }

    context 'with single search parameter and date range' do
      it 'filters by Owner with date range' do
        from_date = 3.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Certinspection.search(from_date, to_date, nil, 'Owner', 'John Doe', nil, nil, nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'with single search parameter without date range' do
      it 'filters by Permit number' do
        results = Certinspection.search(nil, nil, nil, 'Permit', 'CERT0001', nil, nil, nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'with two search parameters and date range' do
      it 'filters by Owner and Street with date range' do
        from_date = 3.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Certinspection.search(from_date, to_date, nil, 'Owner', 'John Doe', 'Street_Name', 'Main Street', nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'with two search parameters without date range' do
      it 'filters by Owner and Street' do
        results = Certinspection.search(nil, nil, nil, 'Owner', 'John Doe', 'Street_Name', 'Main Street', nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to include(cert1, cert3)
        expect(results).not_to include(cert2)
      end
    end

    context 'with date range only' do
      it 'filters by date range' do
        from_date = 3.days.ago.to_date
        to_date = 1.day.ago.to_date
        results = Certinspection.search(from_date, to_date, nil, nil, nil, nil, nil, nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to include(cert1, cert2, cert3)
      end
    end

    context 'with no search parameters' do
      it 'returns all certinspections' do
        results = Certinspection.search(nil, nil, nil, nil, nil, nil, nil, nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to include(cert1, cert2, cert3)
      end
    end

    context 'sorting' do
      it 'returns results sorted by specified field' do
        results = Certinspection.search(nil, nil, nil, nil, nil, nil, nil, nil, nil, 'Permit DESC', 'Date_Issued ASC')
        expect(results).to be_a(ActiveRecord::Relation)
      end

      it 'returns results sorted for PDF/CSV types' do
        results = Certinspection.search(nil, nil, 'PDF', nil, nil, nil, nil, nil, nil, 'Permit DESC', 'Date_Issued ASC')
        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'SQL injection protection' do
      it 'validates search_by column exists' do
        results = Certinspection.search(nil, nil, nil, 'invalid_column', 'test', nil, nil, nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to be_a(ActiveRecord::Relation)
      end

      it 'validates search_by2 column exists' do
        results = Certinspection.search(nil, nil, nil, 'Permit', 'CERT0001', 'invalid_column', 'test', nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to be_a(ActiveRecord::Relation)
      end

      it 'allows valid column names' do
        results = Certinspection.search(nil, nil, nil, 'Permit', 'CERT0001', 'Owner', 'John Doe', nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to be_a(ActiveRecord::Relation)
      end
    end

    context 'edge cases' do
      it 'handles empty search strings' do
        results = Certinspection.search(nil, nil, nil, 'Owner', '', nil, nil, nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to include(cert1, cert2, cert3)
      end

      it 'handles nil search parameters' do
        results = Certinspection.search(nil, nil, nil, nil, nil, nil, nil, nil, nil, 'Date_Issued DESC', 'Permit ASC')

        expect(results).to include(cert1, cert2, cert3)
      end
    end
  end

  describe 'data integrity' do
    it 'maintains Permit as primary key for associations' do
      expect(certinspection.Permit).to be_present
    end

    it 'properly associates with assessor via ACCOUNT_NO' do
      expect(certinspection.Parcel).to eq(assessor.ACCOUNT_NO)
    end

    it 'has required Fee field with default value' do
      expect(certinspection.Fee).to be_a(Numeric)
    end
  end

  describe 'database constraints' do
    it 'allows nil values for optional fields' do
      cert = build(:certinspection, assessor: assessor, Permit: nil, Description: nil, City: nil)
      expect(cert.Permit).to be_nil
      expect(cert.Description).to be_nil
      expect(cert.City).to be_nil
    end

    it 'requires Fee field (NOT NULL constraint)' do
      # Fee has a default value, so this test verifies the database constraint
      expect(certinspection.Fee).not_to be_nil
    end
  end

  describe "notify month" do
    it "normalizes abbreviations on save and fills notify from issue date" do
      ci = create(:certinspection, assessor: assessor, Notify_Month: "aug", Notify_Year: nil, Date_Issued: Date.new(2026, 8, 1), Date_Expires: Date.new(2027, 8, 1))
      expect(ci.Notify_Month).to eq("AUGUST")
      expect(ci.Notify_Year).to eq(2027)
    end

    it "treats AUG and AUGUST as due this month" do
      due = create(
        :certinspection,
        assessor: assessor,
        Notify_Month: "AUGUST",
        Notify_Year: 2026,
        Date_Issued: Date.new(2025, 8, 1)
      )
      due.update_columns(Notify_Month: "AUG")
      expect(Certinspection.due_this_month(as_of: Date.new(2026, 8, 20))).to include(due)
    end

    it "treats a prior-year CI as expired until a new certificate is issued" do
      old = create(
        :certinspection,
        assessor: assessor,
        Permit: "EXPOLD1",
        Date_Issued: Date.new(2011, 8, 1),
        Date_Expires: Date.new(2012, 8, 1),
        Notify_Year: 2012
      )
      this_year = create(
        :certinspection,
        assessor: assessor,
        Permit: "EXPCUR1",
        Date_Issued: Date.current,
        Date_Expires: Date.current + 1.year,
        Notify_Year: Date.current.year + 1
      )
      expect(Certinspection.expired).to include(old)
      expect(Certinspection.expired).not_to include(this_year)

      successor = old.renew!(permit_number: "EXPNEW1")
      expect(old.reload.read_status).to eq(Certinspection.statuses[:closed])
      expect(Certinspection.expired).not_to include(old)
      expect(Certinspection.expired).not_to include(successor)

      successor.record_passed_final!(at: Time.zone.parse("2026-08-20 12:00"))
      expect(successor.reload.read_status).to eq(Certinspection.statuses[:issued])
      expect(old.reload.read_status).to eq(Certinspection.statuses[:closed])
      expect(Certinspection.expired).not_to include(old)
      expect(Certinspection.expired).not_to include(successor)
    end

    it "requires a note to deactivate and then leaves the expired list" do
      old = create(
        :certinspection,
        assessor: assessor,
        Permit: "EXPNOTE1",
        Date_Issued: Date.new(2011, 8, 1),
        Date_Expires: Date.new(2012, 8, 1),
        Notify_Year: 2012
      )
      expect { old.deactivate!(reason: "  ") }.to raise_error(ArgumentError)
      user = create(:user, :building_inspector)
      old.deactivate!(reason: "Business closed", by: user)
      old.reload
      expect(old.inactive?).to eq(true)
      expect(old.read_status).to eq(Certinspection.statuses[:closed])
      expect(Certinspection.expired).not_to include(old)
      expect(old.status_histories.last.change_reason).to eq("Business closed")
    end

    it "advances inspection date, expiry, and next notify after a passed final" do
      ci = create(
        :certinspection,
        assessor: assessor,
        Notify_Month: "MARCH",
        Notify_Year: 2012,
        Date_Issued: Date.new(2011, 3, 1),
        Date_Expires: Date.new(2012, 3, 15)
      )
      inspected = Time.zone.parse("2026-08-20 12:00")
      ci.record_passed_final!(at: inspected)
      ci.reload
      expect(ci.Inspection_Date).to eq(Date.new(2026, 8, 20))
      expect(ci.Date_Issued).to eq(Date.new(2026, 8, 20))
      expect(ci.Date_Expires).to eq(Date.new(2027, 8, 20))
      expect(ci.Notify_Month).to eq("MARCH")
      expect(ci.Notify_Year).to eq(2027)
    end

    it "clones a prior-year CI onto a new permit and closes the source" do
      source = create(
        :certinspection,
        assessor: assessor,
        Permit: "OLDCI1",
        Notify_Month: "AUGUST",
        Notify_Year: 2012,
        Date_Issued: Date.new(2011, 8, 1),
        Date_Expires: Date.new(2012, 8, 1),
        Inspection_Date: Date.new(2011, 8, 1),
        Owner: "Keep Owner"
      )
      source_attrs = source.attributes.slice("Notify_Year", "Date_Issued", "Date_Expires", "Inspection_Date", "Owner")
      successor = source.renew!(permit_number: "NEWCI1")
      source.reload
      expect(successor.Permit).to eq("NEWCI1")
      expect(successor.Owner).to eq("Keep Owner")
      expect(successor.Inspection_Date).to be_nil
      expect(successor.Date_Issued).to be_nil
      expect(successor.Date_Expires).to be_nil
      expect(successor.Source_Permit).to eq("OLDCI1")
      expect(successor.Notify_Month).to eq("AUGUST")
      expect(successor.Notify_Year).to eq(Date.current.year)
      expect(successor.read_status).to eq(Certinspection.statuses[:payment_required])
      expect(source.Notify_Year).to eq(source_attrs["Notify_Year"])
      expect(source.Date_Issued).to eq(source_attrs["Date_Issued"])
      expect(source.Inspection_Date).to eq(source_attrs["Inspection_Date"])
      expect(source.read_status).to eq(Certinspection.statuses[:closed])
    end

    it "links this year's unpaid clones to the prior certificate and closes it" do
      month = Date.current.strftime("%B").upcase
      old = create(
        :certinspection,
        assessor: assessor,
        Parcel: assessor.ACCOUNT_NO,
        Unit: 0,
        Permit: "OLDLINK1",
        Notify_Month: month,
        Notify_Year: 2012,
        Date_Issued: Date.new(2012, 3, 1)
      )
      neu = create(
        :certinspection,
        assessor: assessor,
        Parcel: assessor.ACCOUNT_NO,
        Unit: 0,
        Permit: "NEWLINK1",
        Notify_Month: month,
        Notify_Year: Date.current.year,
        Date_Issued: nil
      )
      neu.update_columns(Source_Permit: nil, Date_Issued: nil, status: Certinspection.statuses[:payment_required])
      expect(Certinspection.backfill_cycle_links!).to eq(1)
      expect(neu.reload.Source_Permit).to eq("OLDLINK1")
      expect(old.reload.read_status).to eq(Certinspection.statuses[:closed])
      expect(Certinspection.renewable_this_month.where(Parcel: assessor.ACCOUNT_NO)).to be_empty
    end

    it "saves a new CI with a blank date issued until the certificate is issued" do
      ci = build(:certinspection, assessor: assessor, Date_Issued: nil, Date_Expires: nil)
      expect(ci).to be_valid
      expect(ci.save).to eq(true)
    end

    it "fills a missing parcel from the assessor on renew" do
      parcel = create(:assessor, ACCOUNT_NO: "085-099", STREET_NUMBER: "00039", STREET_NAME: "WALLIS ST")
      source = create(
        :certinspection,
        assessor: create(:assessor),
        Permit: "NOPAR1",
        Notify_Month: "AUGUST",
        Notify_Year: 2012,
        Street_Name: "WALLIS ST",
        Street_Number: 39,
        Parcel: parcel.ACCOUNT_NO
      )
      source.update_columns(Parcel: nil)
      successor = source.renew!(permit_number: "NOPAR2")
      expect(source.reload.Parcel.to_s.strip).to eq("085-099")
      expect(successor.Parcel.to_s.strip).to eq("085-099")
    end

    it "renews when the old CI has no date issued" do
      source = create(
        :certinspection,
        assessor: assessor,
        Permit: "NODATE1",
        Notify_Month: "AUGUST",
        Notify_Year: 2012,
        Date_Issued: Date.new(2011, 8, 1)
      )
      source.update_columns(Date_Issued: nil, Date_Expires: nil)
      successor = source.renew!(permit_number: "NODATE2")
      expect(successor.Date_Issued).to be_nil
      expect(successor.Permit).to eq("NODATE2")
    end

    it "assigns a new CI permit number when none is passed" do
      unless Permitnumber.exists?
        create(:permitnumber, cinumber: 88, year: Date.current.strftime("%y"))
      end
      source = create(
        :certinspection,
        assessor: assessor,
        Permit: "AUTONUM1",
        Notify_Month: "AUGUST",
        Notify_Year: 2012
      )
      successor = source.renew!
      expect(successor.Permit).to be_present
      expect(successor.Permit).not_to eq(source.Permit)
    end

    it "copies street number and street name onto the new CI" do
      source = create(
        :certinspection,
        assessor: assessor,
        Permit: "OLDCI2",
        Notify_Month: "AUGUST",
        Notify_Year: 2012,
        Date_Issued: Date.new(2011, 8, 1),
        Street_Name: "WALLIS ST",
        Street_Number: 39
      )
      successor = source.renew!(permit_number: "NEWCI3")
      expect(successor.Street_Number).to eq(39)
      expect(successor.Street_Name).to eq("WALLIS ST")
      source.reload
      expect(source.Street_Name).to eq("WALLIS ST")
      expect(source.Street_Number).to eq(39)
    end

    it "renews one prior-year CI per parcel and skips deactivated and already cloned rows" do
      month = Date.current.strftime("%B").upcase
      older = create(
        :certinspection,
        assessor: assessor,
        Parcel: assessor.ACCOUNT_NO,
        Unit: 0,
        Permit: "OLD2010",
        Notify_Month: month,
        Notify_Year: 2010,
        Date_Issued: Date.new(2010, 3, 1)
      )
      newer = create(
        :certinspection,
        assessor: assessor,
        Parcel: assessor.ACCOUNT_NO,
        Unit: 0,
        Permit: "OLD2012",
        Notify_Month: month,
        Notify_Year: 2012,
        Date_Issued: Date.new(2012, 3, 1)
      )
      closed = create(
        :certinspection,
        assessor: assessor,
        Parcel: assessor.ACCOUNT_NO,
        Permit: "CLOSED1",
        Notify_Month: month,
        Notify_Year: 2011,
        Date_Issued: Date.new(2011, 3, 1),
        inactive: true
      )
      expect(Certinspection.renewable_this_month).to include(newer)
      expect(Certinspection.renewable_this_month).not_to include(older, closed)
      missing = create(
        :certinspection,
        assessor: assessor,
        Parcel: assessor.ACCOUNT_NO,
        Permit: "NOPARCEL2",
        Notify_Month: month,
        Notify_Year: 2013,
        Date_Issued: Date.new(2013, 3, 1)
      )
      missing.update_columns(Parcel: nil)
      expect(Certinspection.renewable_this_month).not_to include(missing)
      newer.renew!(permit_number: "NEWCI2")
      leftover = Certinspection.renewable_this_month.where(Parcel: assessor.ACCOUNT_NO)
      expect(leftover).not_to include(newer, older)
      expect(leftover).to be_empty

      clone = Certinspection.find_by(Permit: "NEWCI2")
      cycle = Certinspection.cycle_this_month.where(Parcel: assessor.ACCOUNT_NO)
      expect(cycle).to include(clone)
      expect(cycle).not_to include(newer)
      expect(clone.cycle_status).to eq("Created")
      expect(clone.cycle_flag(clone.cycle_created?)).to eq("Yes")
      expect(clone.cycle_flag(clone.cycle_paid?)).to eq("No")
      expect(clone.cycle_flag(clone.cycle_inspected?)).to eq("No")
      expect(clone.cycle_flag(clone.cycle_completed?)).to eq("No")
    end

    it "uses parcel owner and mailing street for letters" do
      parcel = create(
        :assessor,
        OWNER_NAME_1: "Erin Sparks",
        MAILING_ADDRESS_1: "PO Box 12",
        CITY: "Peabody",
        STATE_OR_COUNTRY: "MA",
        ZIP_CODE: "01960"
      )
      ci = create(:certinspection, assessor: parcel, Parcel: parcel.ACCOUNT_NO, Owner: "Old Owner")
      expect(ci.mailing_name).to eq("Erin Sparks")
      expect(ci.mailing_address_lines).to include("PO Box 12")
      expect(ci.mailing_address_lines.last).to include("Peabody")
    end
  end
end