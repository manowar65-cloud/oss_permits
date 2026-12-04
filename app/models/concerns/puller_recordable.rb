# Frozen copy of who pulled the permit (owner + contractor at submit).
# Later parcel sales or contractor name/license transfers do not rewrite it.
module PullerRecordable
  extend ActiveSupport::Concern

  PullerCard = Struct.new(
    :Name, :Firm, :Phone, :Address, :City, :State, :Zip,
    :LicenseClass, :LicenseNumber, :BusinessLicenseClass, :BusinessLicenseNumber,
    :Flag, :Problem, :Expiration_Date,
    keyword_init: true
  )

  def puller_locked?
    status.to_i != 0
  end

  def parsed_puller_snapshot
    return {} unless self.class.column_names.include?("puller_snapshot")
    raw = self.puller_snapshot
    return {} if raw.blank?

    JSON.parse(raw)
  rescue JSON::ParserError
    {}
  end

  def snapshot_licensee(role = "contractor")
    data = parsed_puller_snapshot[role.to_s]
    return if data.blank?

    PullerCard.new(
      Name: data["name"],
      Firm: data["firm"],
      Phone: data["phone"],
      Address: data["address"],
      City: data["city"],
      State: data["state"],
      Zip: data["zip"],
      LicenseClass: data["class"],
      LicenseNumber: data["number"],
      BusinessLicenseClass: data["business_class"],
      BusinessLicenseNumber: data["business_number"],
      Flag: false,
      Problem: nil,
      Expiration_Date: nil
    )
  end

  def capture_puller_snapshot!
    return unless self.class.column_names.include?("puller_snapshot")
    return if self.puller_snapshot.present?

    payload = {
      "owner_name" => (self.Owner.to_s if respond_to?(:Owner)),
      "owner_phone" => (self.Owner_Phone.to_s if respond_to?(:Owner_Phone)),
      "captured_at" => Time.current.iso8601
    }

    if is_a?(Electric)
      applicant = Contractor.find_for_permit_lookup(self.License_Number, self.License_Class)
      licensee = Contractor.find_for_permit_lookup(self.License_Number_Two, self.License_Class_Two)
      payload["contractor"] = dump_contractor(applicant, self.License_Class, self.License_Number)
      payload["licensee"] = dump_contractor(licensee, self.License_Class_Two, self.License_Number_Two)
    elsif is_a?(Plumbing)
      plumber = Contractor.find_for_permit_lookup(self.Plumber_License_Number, self.Plumber_License_Type)
      payload["contractor"] = dump_contractor(plumber, self.Plumber_License_Type, self.Plumber_License_Number)
    elsif is_a?(Building)
      builder = Contractor.find_for_permit_lookup(self.Contractor_License, "CS")
      payload["contractor"] = dump_contractor(builder, "CS", self.Contractor_License)
      if self.Architect_License.present?
        architect = Contractor.find_for_permit_lookup(self.Architect_License, "AR")
        payload["architect"] = dump_contractor(architect, "AR", self.Architect_License) if architect
      end
    end

    self.puller_snapshot = payload.to_json
  rescue StandardError => e
    Rails.logger.error("capture_puller_snapshot! failed: #{e.class}: #{e.message}")
  end

  private

  def dump_contractor(record, klass = nil, number = nil)
    {
      "name" => record&.Name.presence || (respond_to?(:Plumber_Name) ? self.Plumber_Name : nil),
      "firm" => record&.Firm,
      "phone" => record&.Phone.presence || (respond_to?(:PlumberTelNo) ? self.PlumberTelNo : nil),
      "address" => record&.Address.presence || (respond_to?(:PlumberAddress) ? self.PlumberAddress : nil),
      "city" => record&.City.presence || (respond_to?(:PlumberCity) ? self.PlumberCity : nil),
      "state" => record&.State.presence || (respond_to?(:PlumberState) ? self.PlumberState : nil),
      "zip" => record&.Zip.presence || (respond_to?(:PlumberZipcode) ? self.PlumberZipcode : nil),
      "class" => (record&.LicenseClass.presence || klass).to_s,
      "number" => (record&.LicenseNumber.presence || number).to_s,
      "business_class" => record&.try(:BusinessLicenseClass),
      "business_number" => record&.try(:BusinessLicenseNumber)
    }
  end
end
