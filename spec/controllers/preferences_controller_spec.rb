require 'rails_helper'

RSpec.describe PreferencesController, type: :controller do
  describe "routing" do
    it "routes to #show" do
      expect(get: "/preferences").to route_to("preferences#show")
    end

    it "routes to #update via patch" do
      expect(patch: "/preferences").to route_to("preferences#update")
    end
  end
end