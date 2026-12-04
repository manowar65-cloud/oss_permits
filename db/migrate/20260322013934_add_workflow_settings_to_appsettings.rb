class AddWorkflowSettingsToAppsettings < ActiveRecord::Migration[8.0]
  def change
    add_column :appsettings, :ReviewDeadlineDaysBuilding, :integer, default: 5
    add_column :appsettings, :ReviewDeadlineDaysElectric, :integer, default: 3
    add_column :appsettings, :ReviewDeadlineDaysPlumbing, :integer, default: 3
    add_column :appsettings, :ReviewDeadlineDaysGas, :integer, default: 3

    add_column :appsettings, :InspectionDeadlineDays, :integer, default: 10
    add_column :appsettings, :ApprovalDeadlineDays, :integer, default: 15

    add_column :appsettings, :AutoApprovalThresholdBuilding, :decimal, precision: 10, scale: 2, default: 5000
    add_column :appsettings, :AutoApprovalThresholdElectric, :decimal, precision: 10, scale: 2, default: 1000
    add_column :appsettings, :AutoApprovalThresholdPlumbing, :decimal, precision: 10, scale: 2, default: 1000

    add_column :appsettings, :EmailNotificationsEnabled, :boolean, default: true
    add_column :appsettings, :SmsNotificationsEnabled, :boolean, default: false
    add_column :appsettings, :InAppNotificationsEnabled, :boolean, default: true

    add_column :appsettings, :EscalationEnabled, :boolean, default: true
    add_column :appsettings, :EscalationThresholdHours, :integer, default: 48

    add_column :appsettings, :AutoTransitionEnabled, :boolean, default: false
    add_column :appsettings, :AutoTransitionDelayHours, :integer, default: 72

    add_column :appsettings, :InspectionReminderHours, :integer, default: 24
    add_column :appsettings, :ApprovalReminderHours, :integer, default: 48
    add_column :appsettings, :PaymentReminderHours, :integer, default: 72

    add_column :appsettings, :StripePublishableKey, :string
    add_column :appsettings, :StripeSecretKey, :string
    add_column :appsettings, :StripeWebhookSecret, :string
    add_column :appsettings, :PaymentGatewayEnabled, :boolean, default: false
    add_column :appsettings, :PaymentTestMode, :boolean, default: true
    add_column :appsettings, :PaymentMinimumAmount, :decimal, precision: 10, scale: 2, default: 1.00
    add_column :appsettings, :PaymentMaximumAmount, :decimal, precision: 10, scale: 2, default: 10000.00
  end
end
