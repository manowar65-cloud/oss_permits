xml.instruct! :xml, :version => "1.0"
xml.inspections do
  @inspections.each do |inspection|
    xml.inspection do
      xml.permit inspection.Permit
      xml.inspection_type inspection.InspectionType
      xml.inspector inspection.Inspector
      xml.appt_start inspection.ApptStart
      xml.appt_end inspection.ApptEnd
      xml.location inspection.ApptLocation
      xml.street_number inspection.Street_Number
      xml.unit inspection.Unit
      xml.permit_description inspection.PermitDescription
      xml.pass inspection.Pass
      xml.fail inspection.Fail
      xml.notes inspection.ApptNotes
    end
  end
end