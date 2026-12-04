# Recurring jobs run through Solid Queue (`config/recurring.yml` + `bin/jobs`
# or the Puma solid_queue plugin). This whenever crontab is unused unless you
# still install it with `whenever --update-crontab`.
#
# env :PATH, ENV['PATH']
# set :environment, :production
# set :output, "log/cron.log"
# every 1.hour do
#   runner "WorkflowSchedulerJob.perform_later", name: "workflow-scheduler"
# end
# every 1.day, at: '1:00 am' do
#   runner "PermitExpirationJob.perform_later", name: "permit-expiration"
# end
