require "rails_helper"

RSpec.describe "Solid Queue recurring schedule" do
  let(:schedule) { YAML.load_file(Rails.root.join("config/recurring.yml")) }

  %w[development production].each do |env|
    it "schedules workflow and expiration jobs for #{env}" do
      tasks = schedule.fetch(env)
      expect(tasks.dig("workflow_scheduler", "class")).to eq("WorkflowSchedulerJob")
      expect(tasks.dig("workflow_scheduler", "schedule")).to eq("every hour")
      expect(tasks.dig("permit_expiration", "class")).to eq("PermitExpirationJob")
      expect(tasks.dig("permit_expiration", "schedule")).to eq("at 1am every day")
      expect(tasks.dig("process_paid_permits", "class")).to eq("ProcessPaidPermitsJob")
    end
  end
end
