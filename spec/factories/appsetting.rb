FactoryBot.define do
  factory :appsetting do
    CityName { "Test City" }
    TemplateFolder { "/templates" }
    ViolationFolder { "/violations" }
    DocFolder { "/docs" }
    PlansFolder { "/plans" }
    PlanCommand { "echo test" }
    BuildingCMultiplier { 1.0 }
    BuildingRMultiplier { 1.0 }
    BuildingCMinimum { 150.0 }
    BuildingRMinimum { 100.0 }
    ElectricMultiplier { 1.0 }
    ElectricCMinimum { 50.0 }
    ElectricRMinimum { 25.0 }
    PlumbingCMinimum { 50.0 }
    PlumbingMultiplier { 1.0 }
    PlumbingRMinimum { 25.0 }
    GasCMinimum { 50.0 }
    GasMultiplier { 1.0 }
    GasRMinimum { 25.0 }
    FireCMinimum { 50.0 }
    FireMultiplier { 1.0 }
    FireRMinimum { 25.0 }
    Util_Email { "test@example.com" }
    Util_Email_CC { "cc@example.com" }
    address { "123 Test St" }
    city { "Test City" }
    state { "TS" }
    zip_code { "12345" }
  end
end