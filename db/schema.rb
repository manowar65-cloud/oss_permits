# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_10_17_180000) do
  create_table "BASE", primary_key: "ACCOUNT_NO", id: { type: :string, limit: 20, default: "" }, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "CITY", limit: 25
    t.string "CLASS", limit: 2
    t.string "CONDO_UNIT", limit: 5
    t.integer "LIVING_UNITS", limit: 2
    t.string "MAILING_ADDRESS_1", limit: 40
    t.string "MAILING_ADDRESS_2", limit: 40
    t.string "MAILING_STREET_NAME", limit: 40
    t.string "MAILING_STREET_NUMBER", limit: 10
    t.string "NOTE_1", limit: 30
    t.string "NOTE_2", limit: 30
    t.string "NOTE_3", limit: 30
    t.string "NOTE_4", limit: 30
    t.string "OWNER_NAME_1", limit: 40
    t.string "OWNER_NAME_2", limit: 40
    t.string "OWNER_NAME_3", limit: 25
    t.string "STATE_CLASS", limit: 3
    t.string "STATE_OR_COUNTRY", limit: 5
    t.string "STREET_NAME", limit: 30
    t.string "STREET_NUMBER", limit: 5
    t.string "ZIP_CODE", limit: 10
    t.string "ZONING", limit: 6
  end

  create_table "BuildingTypes", primary_key: "ID", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.string "ConstructionTypes", limit: 50
    t.binary "s_ColLineage", size: :long
    t.string "s_GUID", limit: 36
    t.integer "s_Generation"
    t.binary "s_Lineage", size: :long
    t.index ["ID"], name: "ID"
    t.index ["s_GUID"], name: "s_GUID", unique: true
    t.index ["s_Generation"], name: "s_Generation"
  end

  create_table "InspectionType", primary_key: "ID", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.string "InspectionType", limit: 50
    t.binary "s_ColLineage", size: :long
    t.string "s_GUID", limit: 36
    t.integer "s_Generation"
    t.binary "s_Lineage", size: :long
    t.index ["ID"], name: "ID"
    t.index ["s_GUID"], name: "s_GUID", unique: true
    t.index ["s_Generation"], name: "s_Generation"
  end

  create_table "active_storage_attachments", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "appsettings", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.integer "ActivityWindowDays", default: 60
    t.integer "ApprovalDeadlineDays", default: 15
    t.integer "ApprovalReminderHours", default: 48
    t.decimal "AutoApprovalThresholdBuilding", precision: 10, scale: 2, default: "5000.0"
    t.decimal "AutoApprovalThresholdElectric", precision: 10, scale: 2, default: "1000.0"
    t.decimal "AutoApprovalThresholdPlumbing", precision: 10, scale: 2, default: "1000.0"
    t.integer "AutoTransitionDelayHours", default: 72
    t.boolean "AutoTransitionEnabled", default: false
    t.float "BuildingCMinimum", limit: 53
    t.integer "BuildingCMultiplier"
    t.float "BuildingRMinimum", limit: 53
    t.integer "BuildingRMultiplier"
    t.integer "CardBin"
    t.string "CardPrinter", limit: 50
    t.decimal "CertinspectionFee", precision: 10, scale: 2, default: "0.0"
    t.string "CityName", limit: 50
    t.decimal "CofoFee", precision: 10, scale: 2, default: "0.0"
    t.integer "DefaultBin"
    t.string "DefaultPrinter", limit: 50
    t.string "DocFolder", limit: 50
    t.float "ElectricCMinimum", limit: 53
    t.integer "ElectricMultiplier"
    t.float "ElectricRMinimum", limit: 53
    t.boolean "EmailNotificationsEnabled", default: true
    t.integer "EnvelopeBin"
    t.string "EnvelopePrinter", limit: 50
    t.boolean "EscalationEnabled", default: true
    t.integer "EscalationThresholdHours", default: 48
    t.float "FireCMinimum", limit: 53
    t.integer "FireMultiplier"
    t.float "FireRMinimum", limit: 53
    t.float "GasCMinimum", limit: 53
    t.integer "GasMultiplier"
    t.float "GasRMinimum", limit: 53
    t.boolean "InAppNotificationsEnabled", default: true
    t.integer "InspectionDeadlineDays", default: 10
    t.integer "InspectionReminderHours", default: 24
    t.integer "PaymentExpirationDays", default: 30
    t.boolean "PaymentGatewayEnabled", default: false
    t.decimal "PaymentMaximumAmount", precision: 10, scale: 2, default: "10000.0"
    t.decimal "PaymentMinimumAmount", precision: 10, scale: 2, default: "1.0"
    t.integer "PaymentReminderHours", default: 72
    t.boolean "PaymentTestMode", default: true
    t.string "PlanCommand", limit: 100
    t.string "PlansFolder", limit: 50
    t.float "PlumbingCMinimum", limit: 53
    t.integer "PlumbingMultiplier"
    t.float "PlumbingRMinimum", limit: 53
    t.integer "ReceiptBin"
    t.string "ReceiptPrinter", limit: 50
    t.decimal "ReinspectionFee", precision: 10, scale: 2, default: "50.0"
    t.integer "ReviewDeadlineDaysBuilding", default: 5
    t.integer "ReviewDeadlineDaysElectric", default: 3
    t.integer "ReviewDeadlineDaysGas", default: 3
    t.integer "ReviewDeadlineDaysPlumbing", default: 3
    t.boolean "SmsNotificationsEnabled", default: false
    t.string "StripePublishableKey"
    t.string "StripeSecretKey"
    t.string "StripeWebhookSecret"
    t.string "TemplateFolder", limit: 50
    t.string "Util_Email", limit: 250
    t.string "Util_Email_CC", limit: 250
    t.string "ViolationFolder", limit: 50
    t.string "address"
    t.string "city"
    t.string "logo", limit: 50
    t.integer "slot_duration_minutes", default: 30
    t.string "state"
    t.string "work_days", default: "1,2,3,4,5"
    t.integer "work_end_hour", default: 17
    t.integer "work_start_hour", default: 9
    t.string "zip_code"
  end

  create_table "architects", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "attachments", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.bigint "attachable_id"
    t.string "attachable_type"
    t.string "content_type"
    t.datetime "created_at", precision: nil
    t.string "data_file_description"
    t.integer "data_file_size"
    t.string "description"
    t.string "name"
    t.datetime "updated_at", precision: nil
    t.string "updated_by"
    t.index ["attachable_type", "attachable_id"], name: "index_attachments_on_attachable_type_and_attachable_id"
  end

  create_table "builders", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "class_lic_index", unique: true
  end

  create_table "buildinggroups", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.integer "building_id"
    t.datetime "created_at", precision: nil
    t.integer "load"
    t.string "location"
    t.datetime "updated_at", precision: nil
    t.integer "usegroup_id"
  end

  create_table "buildings", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.boolean "Accepted_Street"
    t.string "Agent"
    t.string "Agent_City"
    t.string "Agent_Phone"
    t.string "Agent_State"
    t.string "Agent_Street"
    t.string "Agent_Street_Number"
    t.string "Agent_Zip"
    t.boolean "Approval"
    t.string "Architect", limit: 50
    t.string "Architect_License", limit: 50
    t.boolean "Architect_Not_Applicable"
    t.string "Architect_Phone", limit: 50
    t.string "Building_Cost"
    t.string "Building_Type", limit: 23
    t.integer "Check_Number"
    t.string "Construction_Type", limit: 50
    t.string "Contractor", limit: 50
    t.string "Contractor_License", limit: 50
    t.string "Contractor_Phone", limit: 50
    t.string "Description"
    t.float "Electric_Fee", limit: 53, default: 0.0, null: false
    t.string "Electrical_Cost"
    t.integer "Engineer_Five"
    t.string "Engineer_Five_Resposibility"
    t.integer "Engineer_Four"
    t.string "Engineer_Four_Resposibility"
    t.integer "Engineer_One"
    t.string "Engineer_One_Resposibility"
    t.integer "Engineer_Six"
    t.string "Engineer_Six_Resposibility"
    t.integer "Engineer_Three"
    t.string "Engineer_Three_Resposibility"
    t.integer "Engineer_Two"
    t.string "Engineer_Two_Resposibility"
    t.date "Entry_Date"
    t.string "Existing_Floor_Area"
    t.integer "Existing_Hazard_Index"
    t.string "Existing_Stories"
    t.string "Existing_Total_Area"
    t.string "Existing_Total_Height"
    t.string "Existing_Use_Group"
    t.decimal "Fee", precision: 19, scale: 2, default: "0.0", null: false
    t.boolean "Final_Co"
    t.float "Fire_Fee", limit: 53, default: 0.0, null: false
    t.string "Flood_Zone"
    t.integer "Front_Yard_Setback_Provided"
    t.integer "Front_Yard_Setback_Required"
    t.integer "Frontage"
    t.float "Gas_Fee", limit: 53, default: 0.0, null: false
    t.integer "General_Contractor"
    t.boolean "General_Contractor_Applicable"
    t.boolean "General_Contractor_Not_Applicable"
    t.integer "HIC"
    t.string "Insurance_Type"
    t.boolean "Liability"
    t.integer "Lot_Area"
    t.string "Mechanical_Fire_Cost"
    t.string "Mechanical_Hvac_Cost"
    t.string "Notes"
    t.boolean "Outside_Flood_Zone"
    t.string "Owner", limit: 50
    t.string "Owner_Agent"
    t.string "Owner_Agent_Declaration"
    t.string "Owner_Agent_Signature"
    t.boolean "Owner_Authorization"
    t.string "Owner_Authorized_Agent"
    t.string "Owner_City"
    t.string "Owner_Phone", limit: 50
    t.string "Owner_State"
    t.string "Owner_Street"
    t.string "Owner_Street_Number"
    t.string "Owner_Zip"
    t.string "Parcel", limit: 10
    t.date "Payment_Date"
    t.string "Permit", limit: 9
    t.string "Permit_Type", limit: 50
    t.string "Plumbing_Cost"
    t.float "Plumbing_Fee", limit: 53, default: 0.0, null: false
    t.integer "Proposed_Floor_Area"
    t.integer "Proposed_Hazard_Index"
    t.integer "Proposed_Stories"
    t.integer "Proposed_Total_Area"
    t.integer "Proposed_Total_Height"
    t.string "Proposed_Use_Group"
    t.integer "Rear_Yard_Setback_Provided"
    t.integer "Rear_Yard_Setback_Required"
    t.string "Sewage_Disposal_System"
    t.integer "Side_Yard_Setback_Provided"
    t.integer "Side_Yard_Setback_Required"
    t.boolean "Signed_Workers_Comp"
    t.string "Specify_Insurance"
    t.string "Street_Name"
    t.integer "Street_Number"
    t.boolean "Structural_Peer_Review"
    t.boolean "Temp_Co"
    t.string "Unit", limit: 10
    t.string "Use_Group", limit: 10
    t.string "Water_Supply"
    t.string "Zoning", limit: 50
    t.datetime "approved_at"
    t.bigint "assigned_to"
    t.datetime "created_at", precision: nil, null: false
    t.string "created_by", null: false
    t.bigint "current_workflow_id"
    t.string "docs_content_type"
    t.string "docs_file_description"
    t.string "docs_file_name"
    t.integer "docs_file_size"
    t.datetime "docs_updated_at", precision: nil
    t.datetime "due_date"
    t.datetime "expires_at"
    t.boolean "is_ongoing", default: false
    t.datetime "issued_at"
    t.datetime "last_activity_at"
    t.string "planlocation", limit: 50
    t.string "priority", default: "normal"
    t.text "puller_snapshot"
    t.string "signature", null: false
    t.integer "status", default: 0
    t.datetime "submitted_at"
    t.decimal "total_cost", precision: 10, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", precision: nil
    t.string "updated_by"
    t.index ["current_workflow_id"], name: "fk_rails_e8cea18e00"
  end

  create_table "certificate_fees", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.string "certificate_type", null: false
    t.datetime "created_at", null: false
    t.decimal "fee", precision: 10, scale: 2, default: "0.0"
    t.boolean "is_active", default: true
    t.datetime "updated_at", null: false
    t.index ["certificate_type"], name: "index_certificate_fees_on_certificate_type"
  end

  create_table "certinspections", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.integer "Check_Number"
    t.string "City", limit: 50
    t.date "Date_Expires"
    t.date "Date_Issued"
    t.string "Description", limit: 50
    t.decimal "Fee", precision: 10, default: "0", null: false
    t.date "Inspection_Date"
    t.string "LiqEntLicense", limit: 50
    t.string "Notify_Month", limit: 50
    t.integer "Notify_Year"
    t.string "Owner", limit: 50
    t.string "Parcel", limit: 12
    t.date "Payment_Date"
    t.string "Permit", limit: 50
    t.string "Placeofassembly", limit: 50
    t.string "Premises", limit: 50
    t.string "STORY1", limit: 50
    t.string "STORY10", limit: 50
    t.string "STORY11", limit: 50
    t.string "STORY12", limit: 50
    t.string "STORY2", limit: 50, collation: "utf8mb3_bin"
    t.string "STORY3", limit: 50
    t.string "STORY4", limit: 50
    t.string "STORY5", limit: 50
    t.string "STORY6", limit: 50
    t.string "STORY7", limit: 50
    t.string "STORY8", limit: 50
    t.string "STORY9", limit: 50
    t.string "Source_Permit", limit: 50
    t.string "State", limit: 50
    t.string "Street_Name", limit: 50
    t.integer "Street_Number"
    t.string "Temp_Conditions"
    t.string "Total_Load", limit: 50
    t.integer "Unit"
    t.string "Zip", limit: 50
    t.boolean "inactive", default: false
    t.integer "status"
  end

  create_table "cofos", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "CONumber", limit: 50
    t.integer "Check_Number"
    t.datetime "Date_Expires", precision: nil
    t.datetime "Entry_Date", precision: nil
    t.decimal "Fee", precision: 10, default: "0", null: false
    t.boolean "Final"
    t.string "Parcel", limit: 12
    t.date "Payment_Date"
    t.string "Permit", limit: 50
    t.string "Stipulations"
    t.boolean "Temp"
    t.string "Type", limit: 100
  end

  create_table "constructionsupervisors", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "constructiontypes", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Name", limit: 50
  end

  create_table "contractors", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "BusinessLicenseClass", limit: 16
    t.string "BusinessLicenseNumber", limit: 50
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30, null: false
    t.string "LicenseNumber", limit: 50
    t.string "LicenseType", limit: 30
    t.string "Name", limit: 50
    t.boolean "Online_Access", null: false
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "Security_License", limit: 20
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.datetime "current_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "encrypted_password", default: "", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "last_sign_in_at"
    t.string "last_sign_in_ip"
    t.datetime "locked_at"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "sign_in_count", default: 0, null: false
    t.string "unlock_token"
    t.index ["reset_password_token"], name: "index_contractors_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_contractors_on_unlock_token", unique: true
  end

  create_table "cotypes", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "CoType", limit: 50
  end

  create_table "deadlines", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.boolean "completed", default: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.integer "created_by_id"
    t.string "deadline_type", null: false
    t.datetime "due_at", null: false
    t.text "notes"
    t.bigint "trackable_id", null: false
    t.string "trackable_type", null: false
    t.datetime "updated_at", null: false
    t.index ["completed"], name: "index_deadlines_on_completed"
    t.index ["due_at"], name: "index_deadlines_on_due_at"
    t.index ["trackable_type", "trackable_id"], name: "index_deadlines_on_trackable"
  end

  create_table "departments", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Department", limit: 50
  end

  create_table "doctypes", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.text "Body"
    t.string "Document", limit: 50
  end

  create_table "documents", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.text "Body"
    t.text "CodeViolation"
    t.text "CodeViolation1"
    t.text "CodeViolation2"
    t.text "CodeViolation3"
    t.text "CodeViolation4"
    t.text "CodeViolation5"
    t.date "Date_of_Notice"
    t.string "Description"
    t.string "DocType", limit: 50
    t.string "Document_Location", limit: 250
    t.date "Due_Date"
    t.date "Entry_Date"
    t.boolean "Final", null: false
    t.string "Inspector", limit: 50
    t.string "Owner", limit: 50
    t.string "Owner_Address", limit: 50
    t.string "Owner_City", limit: 50
    t.string "Owner_State", limit: 50
    t.string "Owner_Zip", limit: 50
    t.string "Parcel", limit: 12
    t.string "Permit", limit: 20
    t.string "Permit_Type", limit: 50
    t.string "Street_Name", limit: 50
    t.integer "Street_Number"
    t.integer "Unit"
    t.integer "Units"
    t.datetime "created_at", precision: nil
    t.string "updated_by"
  end

  create_table "electrics", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.integer "AC"
    t.integer "AC_Tons"
    t.boolean "Approval"
    t.integer "Ballasts"
    t.decimal "Building_Cost", precision: 10, default: "0", null: false
    t.string "Building_Permit_Number", limit: 10
    t.string "Business_License_Class", limit: 16
    t.string "Business_License_Number", limit: 50
    t.integer "Check_Number"
    t.integer "Data_Wiring_Devices"
    t.string "Description"
    t.integer "Dishwashers"
    t.integer "Disposals"
    t.integer "Dryers"
    t.integer "EBUs"
    t.string "Electrician_Email", limit: 60
    t.date "Entry_Date"
    t.integer "Estimated_Value"
    t.string "Existing_Service_Amps", limit: 6
    t.integer "Existing_Service_Meters"
    t.boolean "Existing_Service_Overhead"
    t.boolean "Existing_Service_Underground"
    t.string "Existing_Service_Volts", limit: 7
    t.decimal "Fee", precision: 19, scale: 2, default: "0.0", null: false
    t.string "Feeder_Ampacity"
    t.boolean "Final_Co"
    t.integer "Fire_Alarm_Alerting_Devices"
    t.string "Fire_Alarm_Connection", limit: 50
    t.integer "Fire_Alarm_Initiating_Devices"
    t.integer "Fire_Alarm_Self_Contained_Devices"
    t.integer "Fire_Alarm_Zones"
    t.integer "Gas_Burners"
    t.integer "Generators"
    t.integer "Generators_KVA"
    t.integer "Heat_Pump"
    t.integer "Heat_Pump_KW"
    t.integer "Heat_Pump_Tons"
    t.integer "Heating_Appliances"
    t.integer "Heating_Appliances_KW"
    t.integer "Hot_Tubs"
    t.integer "Hydromassage_Bathtubs"
    t.string "Insurance_Type"
    t.string "License_Class", limit: 30
    t.string "License_Class_Two", limit: 30
    t.integer "License_Number"
    t.integer "License_Number_Two"
    t.integer "Luminaire_Outlet"
    t.integer "Luminaires"
    t.integer "Motors"
    t.integer "Motors_HP"
    t.integer "New_Service_Amps"
    t.integer "New_Service_Meters"
    t.boolean "New_Service_Overhead"
    t.boolean "New_Service_Underground"
    t.string "New_Service_Volts", limit: 8
    t.string "Notes"
    t.integer "Oil_Burners"
    t.string "Owner", limit: 200
    t.integer "Owner_Agent_Phone"
    t.string "Owner_Agent_Signature"
    t.string "Owner_Phone", limit: 12
    t.integer "Paddle_Fans"
    t.string "Parcel", limit: 10
    t.date "Payment_Date"
    t.string "Permit", limit: 9
    t.integer "Ranges"
    t.integer "Receptacles"
    t.integer "Recessed_Luminaires"
    t.string "Security_License", limit: 50
    t.integer "Security_System_Devices"
    t.integer "Signs"
    t.integer "Space_Heating_KW"
    t.string "Specify_Insurance"
    t.string "Street_Name"
    t.integer "Street_Number"
    t.string "Swimming_Pool"
    t.integer "Switches"
    t.integer "Telecomm_Devices"
    t.boolean "Temp_Co"
    t.boolean "Temporary_Service"
    t.integer "Transformers"
    t.integer "Transformers_KVA"
    t.string "Unit", limit: 10
    t.string "Util_Authorization_Number", limit: 10
    t.integer "Water_Heaters"
    t.integer "Water_Heaters_KW"
    t.datetime "Work_to_Start", precision: nil
    t.datetime "approved_at"
    t.bigint "assigned_to"
    t.datetime "created_at", precision: nil, null: false
    t.string "created_by", null: false
    t.bigint "current_workflow_id"
    t.string "docs_content_type"
    t.string "docs_file_description"
    t.string "docs_file_name"
    t.integer "docs_file_size"
    t.datetime "docs_updated_at", precision: nil
    t.datetime "due_date"
    t.datetime "expires_at"
    t.boolean "is_ongoing", default: false
    t.datetime "issued_at"
    t.datetime "last_activity_at"
    t.string "occupancy_type"
    t.string "priority", default: "normal"
    t.text "puller_snapshot"
    t.string "signature", null: false
    t.integer "status", default: 0
    t.datetime "submitted_at"
    t.decimal "total_cost", precision: 10, scale: 2, default: "0.0"
    t.datetime "updated_at", precision: nil
    t.string "updated_by"
    t.index ["License_Number", "License_Class"], name: "License_Number"
    t.index ["License_Number_Two", "License_Class_Two"], name: "License_Number_Two"
    t.index ["current_workflow_id"], name: "fk_rails_cf556ab175"
  end

  create_table "engineers", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "hics", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "in_app_notifications", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "data", size: :long, null: false, collation: "utf8mb4_bin"
    t.boolean "read", default: false
    t.datetime "read_at"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["created_at"], name: "index_in_app_notifications_on_created_at"
    t.index ["read"], name: "index_in_app_notifications_on_read"
    t.index ["user_id"], name: "index_in_app_notifications_on_user_id"
    t.check_constraint "json_valid(`data`)", name: "data"
  end

  create_table "inspection_types", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Type", limit: 50
  end

  create_table "inspections", charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.datetime "ApptEnd", precision: nil
    t.time "ApptLength"
    t.string "ApptLocation", limit: 100
    t.text "ApptNotes", size: :medium
    t.binary "ApptReminder", limit: 1
    t.datetime "ApptStart", precision: nil
    t.boolean "EmailSent"
    t.boolean "Exported"
    t.boolean "Fail"
    t.string "Floor_Wing", limit: 50
    t.string "InspectionType", limit: 50
    t.string "Inspector", limit: 100
    t.integer "Meter_Qty"
    t.string "PMLPUtil_Number", limit: 50
    t.string "Parcel", limit: 10
    t.boolean "Pass"
    t.string "Permit", limit: 50
    t.text "PermitDescription", size: :medium
    t.integer "Reinspection_Count", default: 0
    t.decimal "Reinspection_Fee", precision: 10, scale: 2, default: "0.0"
    t.boolean "Reinspection_Paid", default: false
    t.boolean "Reinspection_Required", default: false
    t.integer "ReminderMinutes"
    t.integer "Sequence", default: 0, null: false
    t.integer "Street_Number", default: 0, null: false
    t.integer "Unit", default: 0
    t.float "latitude"
    t.float "longitude"
    t.string "permitType", limit: 50
    t.integer "status", default: 0
  end

  create_table "inspectors", primary_key: "ID", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.string "Inspector", limit: 50
    t.string "Type", limit: 50
    t.binary "s_ColLineage", size: :long
    t.string "s_GUID", limit: 36
    t.integer "s_Generation"
    t.binary "s_Lineage", size: :long
    t.index ["s_GUID"], name: "s_GUID", unique: true
    t.index ["s_Generation"], name: "s_Generation"
  end

  create_table "issues", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Issue", null: false
  end

  create_table "journeymanelectricians", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "journeymangasfitters", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "journeymanplumbers", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "licenseclasses", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.string "Name", null: false
    t.string "code", limit: 16
    t.string "description"
    t.string "slot", limit: 16
    t.string "state", limit: 4
    t.string "trade", limit: 20
    t.index ["state", "code"], name: "index_licenseclasses_on_state_and_code", unique: true
  end

  create_table "licensetypes", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Name", limit: 20
  end

  create_table "masterelectricians", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "mastergasfitters", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "masterplumbers", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "miscreceipts", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.integer "Check_Number"
    t.string "Description", limit: 50
    t.date "Entry_Date"
    t.decimal "Fee", precision: 19, scale: 4
    t.string "Name", limit: 50
    t.date "Payment_Date"
    t.string "Permit", limit: 10
    t.string "Street_Name", limit: 50
    t.integer "Street_Number"
    t.index ["id"], name: "ID"
  end

  create_table "payments", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.bigint "contractor_id"
    t.datetime "created_at", null: false
    t.text "failure_reason"
    t.string "notes"
    t.integer "payment_method"
    t.string "payment_number", null: false
    t.bigint "paymentable_id", null: false
    t.string "paymentable_type", null: false
    t.datetime "processed_at"
    t.bigint "processed_by_id"
    t.string "receipt_url"
    t.integer "status", default: 0
    t.string "stripe_charge_id"
    t.string "stripe_payment_intent_id"
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["contractor_id"], name: "index_payments_on_contractor_id"
    t.index ["created_at"], name: "index_payments_on_created_at"
    t.index ["payment_number"], name: "index_payments_on_payment_number", unique: true
    t.index ["paymentable_type", "paymentable_id"], name: "index_payments_on_paymentable_type_and_paymentable_id"
    t.index ["status"], name: "index_payments_on_status"
    t.index ["stripe_payment_intent_id"], name: "index_payments_on_stripe_payment_intent_id"
  end

  create_table "permit_statuses", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "description"
    t.boolean "is_active", default: true
    t.string "name", null: false
    t.integer "sort_order", default: 0
    t.datetime "updated_at", null: false
    t.index ["is_active"], name: "index_permit_statuses_on_is_active"
    t.index ["name"], name: "index_permit_statuses_on_name", unique: true
  end

  create_table "permitfixtures", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", precision: nil
    t.string "location"
    t.integer "plumbing_fixture_id"
    t.integer "plumbing_id"
    t.integer "quantity"
    t.datetime "updated_at", precision: nil
  end

  create_table "permitnumbers", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.integer "appnumber", null: false
    t.integer "buildingnumber"
    t.integer "cinumber"
    t.integer "conumber"
    t.integer "electricnumber"
    t.integer "gasnumber"
    t.integer "plumbingnumber"
    t.integer "ticketnumber", null: false
    t.integer "utilnumber"
    t.text "year"
  end

  create_table "permits", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.string "ACCOUNT_NO"
    t.string "Address", null: false
    t.string "Description"
    t.datetime "EntryDate", null: false
    t.decimal "Fee", precision: 10, scale: 2
    t.string "LicenseNumber"
    t.string "Owner", null: false
    t.string "Permit", null: false
    t.string "Permit_Type"
    t.string "Status"
    t.string "Unit"
    t.boolean "approval"
    t.datetime "approved_at"
    t.bigint "assigned_to"
    t.datetime "created_at", null: false
    t.bigint "current_workflow_id"
    t.datetime "due_date"
    t.datetime "expires_at"
    t.datetime "issued_at"
    t.string "priority", default: "normal"
    t.datetime "submitted_at"
    t.datetime "updated_at", null: false
    t.index ["ACCOUNT_NO"], name: "index_permits_on_ACCOUNT_NO"
    t.index ["LicenseNumber"], name: "index_permits_on_LicenseNumber"
    t.index ["Permit"], name: "index_permits_on_Permit", unique: true
    t.index ["current_workflow_id"], name: "fk_rails_165be3f47e"
  end

  create_table "permittypes", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Name", limit: 50
  end

  create_table "plans", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 45
    t.string "Box", limit: 10
    t.string "Lot", limit: 6
    t.string "Map", limit: 6
    t.string "Map_Lot", limit: 12
    t.string "Owner", limit: 45
    t.string "Permit", limit: 20
    t.string "Remarks", limit: 45
  end

  create_table "plumbing_fixtures", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.string "Name"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "plumbingfixtures", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.string "Name"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "plumbings", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.boolean "Approval"
    t.float "Building_Cost", limit: 53
    t.string "Building_Permit_Number", limit: 50
    t.integer "Check_Number"
    t.string "Description"
    t.date "Entry_Date"
    t.string "FINote"
    t.decimal "Fee", precision: 19, scale: 2, default: "0.0", null: false, unsigned: true
    t.boolean "Final_Co"
    t.string "Insurance_Type"
    t.boolean "Liability_No"
    t.boolean "Liability_Yes"
    t.string "Occupancy_Type", limit: 25
    t.string "Owner", limit: 50
    t.string "Owner_Agent"
    t.string "Owner_Agent_Signature"
    t.string "Owner_Phone", limit: 15
    t.string "Parcel", limit: 10
    t.date "Payment_Date"
    t.string "Permit", limit: 9
    t.string "Permit_Type", limit: 15
    t.boolean "Plans_Submitted"
    t.string "PlumberAddress", limit: 30
    t.string "PlumberCity", limit: 25
    t.string "PlumberState", limit: 2
    t.string "PlumberTelNo", limit: 50
    t.string "PlumberZipcode", limit: 50
    t.string "Plumber_License_Number", limit: 10
    t.string "Plumber_License_Type", limit: 25
    t.string "Plumber_Name", limit: 50
    t.string "Plumber_Name_Two", limit: 50
    t.string "RINote"
    t.string "Specify_Insurance"
    t.string "Street_Name", limit: 50
    t.integer "Street_Number"
    t.boolean "Temp_Co"
    t.string "Unit", limit: 10
    t.string "Work_Type", limit: 25
    t.datetime "approved_at"
    t.bigint "assigned_to"
    t.datetime "created_at", precision: nil, null: false
    t.string "created_by", null: false
    t.bigint "current_workflow_id"
    t.string "docs_content_type"
    t.string "docs_file_description"
    t.integer "docs_file_size"
    t.datetime "docs_updated_at", precision: nil
    t.datetime "due_date"
    t.datetime "expires_at"
    t.boolean "is_ongoing", default: false
    t.datetime "issued_at"
    t.datetime "last_activity_at"
    t.string "priority", default: "normal"
    t.text "puller_snapshot"
    t.string "signature", null: false
    t.integer "status", default: 0
    t.datetime "submitted_at"
    t.decimal "total_cost", precision: 10, scale: 2
    t.datetime "updated_at", precision: nil
    t.string "updated_by"
    t.index ["current_workflow_id"], name: "fk_rails_a909eb9b4e"
  end

  create_table "reinspection_fees", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.decimal "base_fee", precision: 10, scale: 2, default: "50.0"
    t.datetime "created_at", null: false
    t.string "inspection_type", null: false
    t.boolean "is_active", default: true
    t.string "permit_type", default: "All"
    t.decimal "second_fee", precision: 10, scale: 2, default: "100.0"
    t.decimal "third_fee", precision: 10, scale: 2, default: "200.0"
    t.datetime "updated_at", null: false
    t.index ["inspection_type", "permit_type"], name: "index_reinspection_fees_on_inspection_type_and_permit_type"
  end

  create_table "roles", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.string "name", limit: 20
  end

  create_table "roles_users", id: false, charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.integer "role_id"
    t.integer "user_id"
  end

  create_table "securityfirealarmbusinesses", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "securityfirealarminstallers", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Address", limit: 80
    t.string "Certificate"
    t.string "City", limit: 20
    t.string "Email", limit: 50
    t.datetime "EntryDate", precision: nil
    t.date "Expiration_Date"
    t.string "Firm", limit: 60
    t.boolean "Flag"
    t.string "LicenseClass", limit: 30
    t.integer "LicenseNumber"
    t.string "Name", limit: 50
    t.string "Phone", limit: 20
    t.text "Problem", size: :long
    t.string "State", limit: 2
    t.string "Type"
    t.string "Zip", limit: 11
    t.index ["LicenseClass", "LicenseNumber"], name: "LicenseClass"
  end

  create_table "solid_queue_blocked_executions", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.string "concurrency_key", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error"
    t.bigint "job_id", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.string "active_job_id"
    t.text "arguments"
    t.string "class_name", null: false
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "finished_at"
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.datetime "scheduled_at"
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "queue_name", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "hostname"
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.text "metadata"
    t.string "name", null: false
    t.integer "pid", null: false
    t.bigint "supervisor_id"
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.datetime "run_at", null: false
    t.string "task_key", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.text "arguments"
    t.string "class_name"
    t.string "command", limit: 2048
    t.datetime "created_at", null: false
    t.text "description"
    t.string "key", null: false
    t.integer "priority", default: 0
    t.string "queue_name"
    t.string "schedule", null: false
    t.boolean "static", default: true, null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.datetime "scheduled_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.integer "value", default: 1, null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "status_histories", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.text "change_reason"
    t.bigint "changed_by_id"
    t.string "changed_by_type"
    t.datetime "created_at", null: false
    t.text "metadata", size: :long, default: "{}", collation: "utf8mb4_bin"
    t.string "new_status", null: false
    t.string "old_status"
    t.bigint "trackable_id", null: false
    t.string "trackable_type", null: false
    t.datetime "updated_at", null: false
    t.index ["changed_by_type", "changed_by_id"], name: "index_status_histories_on_changed_by"
    t.index ["created_at"], name: "index_status_histories_on_created_at"
    t.index ["trackable_type", "trackable_id"], name: "index_status_histories_on_trackable"
    t.check_constraint "json_valid(`metadata`)", name: "metadata"
  end

  create_table "tickets", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Caller", limit: 50
    t.string "Caller_Address", limit: 50
    t.string "Caller_City", limit: 50
    t.string "Caller_Email", limit: 50
    t.string "Caller_Phone", limit: 6
    t.string "Caller_State", limit: 50
    t.string "Caller_Zip", limit: 50
    t.string "Check_Number"
    t.date "Date_of_Notice"
    t.string "Department", limit: 50
    t.string "Description"
    t.date "Due_Date"
    t.date "Entry_Date"
    t.decimal "Fee", precision: 10, scale: 2, default: "0.0"
    t.boolean "Final_Co"
    t.string "Inspector", limit: 50
    t.string "Issue"
    t.string "Notes"
    t.boolean "Paid", default: false
    t.string "Parcel", limit: 12
    t.date "Payment_Date"
    t.string "Permit", null: false
    t.string "Street_Name", limit: 50
    t.integer "Street_Number"
    t.integer "Unit"
    t.integer "Units"
    t.date "created_at", null: false
    t.string "docs_content_type"
    t.string "docs_file_name"
    t.integer "docs_file_siza"
    t.datetime "docs_updated_at", precision: nil
    t.string "taken_by"
    t.date "updated_at", null: false
    t.text "updated_by"
  end

  create_table "usegroups", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.string "usegroup", limit: 30
  end

  create_table "users", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.integer "admin", limit: 1
    t.string "auth_token"
    t.string "authenticated_token"
    t.string "authentication_token"
    t.datetime "confirmation_sent_at", precision: nil
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.datetime "created_at", precision: nil
    t.datetime "current_sign_in_at", precision: nil
    t.string "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", limit: 128, default: "", null: false
    t.integer "failed_attempts", default: 0
    t.string "ics_feed_token"
    t.text "inspector_types"
    t.datetime "last_sign_in_at", precision: nil
    t.string "last_sign_in_ip"
    t.datetime "locked_at", precision: nil
    t.string "name", null: false
    t.string "password_salt"
    t.datetime "remember_created_at", precision: nil
    t.datetime "reset_password_sent_at", precision: nil
    t.string "reset_password_token"
    t.text "roles"
    t.integer "sign_in_count", default: 0
    t.integer "slot_duration_minutes"
    t.string "title", null: false
    t.string "unlock_token"
    t.datetime "updated_at", precision: nil
    t.string "work_days"
    t.integer "work_end_hour"
    t.integer "work_start_hour"
    t.index ["auth_token"], name: "index_users_on_auth_token", unique: true
    t.index ["authentication_token"], name: "index_users_on_authentication_token", unique: true
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["ics_feed_token"], name: "index_users_on_ics_feed_token", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
  end

  create_table "violation_fees", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "effective_date"
    t.date "expiration_date"
    t.decimal "first_offense_fee", precision: 10, scale: 2, default: "0.0"
    t.boolean "is_active", default: true
    t.string "issue_name", null: false
    t.decimal "max_daily_fee", precision: 10, scale: 2
    t.decimal "max_monthly_fee", precision: 10, scale: 2
    t.string "recurrence"
    t.decimal "recurrence_fee", precision: 10, scale: 2, default: "0.0"
    t.datetime "updated_at", null: false
    t.index ["issue_name"], name: "index_violation_fees_on_issue_name"
  end

  create_table "violations", primary_key: "ID", id: :integer, charset: "latin1", collation: "latin1_swedish_ci", force: :cascade do |t|
    t.string "CodeViolation"
    t.string "CodeViolation1"
    t.string "CodeViolation2"
    t.string "CodeViolation3"
    t.string "CodeViolation4"
    t.string "CodeViolation5"
    t.datetime "DateofNotice", precision: nil
    t.string "DocumentLocation", limit: 250
    t.datetime "DueDate", precision: nil
    t.string "Map_Lot", limit: 50
    t.string "Permit#", limit: 6
    t.string "PermitType", limit: 50
    t.string "PropertyAddress", limit: 50
    t.datetime "TodayDate", precision: nil
    t.integer "Units"
    t.string "Violationtype", limit: 50
    t.string "myInspector", limit: 50
    t.binary "s_ColLineage", size: :long
    t.string "s_GUID", limit: 36
    t.integer "s_Generation"
    t.binary "s_Lineage", size: :long
    t.index ["CodeViolation"], name: "CodeViolation"
    t.index ["CodeViolation1"], name: "CodeViolation1"
    t.index ["CodeViolation2"], name: "CodeViolation2"
    t.index ["CodeViolation3"], name: "CodeViolation3"
    t.index ["CodeViolation4"], name: "CodeViolation4"
    t.index ["CodeViolation5"], name: "CodeViolation5"
    t.index ["s_GUID"], name: "s_GUID", unique: true
    t.index ["s_Generation"], name: "s_Generation"
  end

  create_table "wetlands", id: :integer, charset: "utf8mb3", collation: "utf8mb3_general_ci", options: "ENGINE=MyISAM", force: :cascade do |t|
    t.string "Map_Lot"
    t.string "Street_Name"
    t.string "Street_Number"
  end

  create_table "workflow_audits", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "from_status"
    t.text "reason"
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.string "to_status", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.integer "workflow_id"
    t.integer "workflow_step_id"
    t.index ["created_at"], name: "index_workflow_audits_on_created_at"
    t.index ["record_type", "record_id"], name: "index_workflow_audits_on_record"
    t.index ["user_id"], name: "index_workflow_audits_on_user_id"
    t.index ["workflow_id"], name: "index_workflow_audits_on_workflow_id"
  end

  create_table "workflow_notification_logs", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "metadata", size: :long, default: "{}", collation: "utf8mb4_bin"
    t.string "notification_type", null: false
    t.integer "recipients_count", default: 0
    t.integer "record_id", null: false
    t.string "record_type", null: false
    t.datetime "sent_at", null: false
    t.datetime "updated_at", null: false
    t.index ["notification_type"], name: "index_workflow_notification_logs_on_notification_type"
    t.index ["record_type", "record_id"], name: "index_workflow_notification_logs_on_record_type_and_record_id"
    t.index ["sent_at"], name: "index_workflow_notification_logs_on_sent_at"
    t.check_constraint "json_valid(`metadata`)", name: "metadata"
  end

  create_table "workflow_steps", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.boolean "auto_transition", default: false
    t.text "conditions", size: :long, default: "{}", collation: "utf8mb4_bin"
    t.datetime "created_at", null: false
    t.boolean "notification_required", default: false
    t.bigint "permit_status_id", null: false
    t.integer "step_order", null: false
    t.integer "transition_delay_hours"
    t.datetime "updated_at", null: false
    t.bigint "workflow_id", null: false
    t.index ["permit_status_id"], name: "index_workflow_steps_on_permit_status_id"
    t.index ["workflow_id", "permit_status_id"], name: "index_workflow_steps_on_workflow_id_and_permit_status_id", unique: true
    t.index ["workflow_id", "step_order"], name: "index_workflow_steps_on_workflow_id_and_step_order", unique: true
    t.index ["workflow_id"], name: "index_workflow_steps_on_workflow_id"
    t.check_constraint "json_valid(`conditions`)", name: "conditions"
  end

  create_table "workflows", charset: "utf8mb3", collation: "utf8mb3_general_ci", force: :cascade do |t|
    t.text "configuration", size: :long, default: "{}", collation: "utf8mb4_bin"
    t.datetime "created_at", null: false
    t.boolean "is_active", default: true
    t.string "name", null: false
    t.string "permit_type", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_workflows_on_name", unique: true
    t.index ["permit_type", "is_active"], name: "index_workflows_on_permit_type_and_is_active"
    t.check_constraint "json_valid(`configuration`)", name: "configuration"
  end

  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "permits", "workflows", column: "current_workflow_id"
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "workflow_steps", "permit_statuses"
  add_foreign_key "workflow_steps", "workflows"
end
