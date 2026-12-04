# lib/tasks/migrate_attachments.rake
namespace :attachments do
  desc "Migrate Paperclip attachments to Active Storage"
  task migrate_to_active_storage: :environment do
    Attachment.find_each do |attachment|
      next unless attachment.data.exists? # Paperclip method
      file_path = attachment.data.path
      next unless File.exist?(file_path)

      attachment.data.attach(
        io: File.open(file_path),
        filename: attachment.data_file_name,
        content_type: attachment.data_content_type
      )
      puts "Migrated attachment #{attachment.id}"
    end
  end
end