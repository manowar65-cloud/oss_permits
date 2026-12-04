# spec/factories/attachments.rb
FactoryBot.define do
  factory :attachment do
    name { "Test Attachment" }
    data_file_description { "Test file description" }
    content_type { "application/pdf" }
    attachable_type { "Building" }
    attachable_id { 1 }
    updated_by { "Test User" }

    # For testing file uploads, we'll use a simple approach
    after(:build) do |attachment|
      # Create a temporary file for testing
      temp_file = Tempfile.new(['test', '.txt'])
      temp_file.write("Test file content")
      temp_file.rewind

      # Attach the file using ActiveStorage
      attachment.data.attach(
        io: temp_file,
        filename: 'test.txt',
        content_type: 'text/plain'
      )

      # Don't close/unlink the file immediately - let ActiveStorage handle it
      # The file will be cleaned up by ActiveStorage after upload
    end

    trait :with_image do
      after(:build) do |attachment|
        # Create a minimal valid JPEG file
        temp_file = Tempfile.new(['test_image', '.jpg'])
        # Minimal JPEG header (this is a very basic valid JPEG)
        jpeg_data = "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00\x01\x01\x01\x00H\x00H\x00\x00\xFF\xC0\x00\x11\x08\x00\x01\x00\x01\x01\x01\x11\x00\x02\x11\x01\x03\x11\x01\xFF\xC4\x00\x14\x00\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x08\xFF\xC4\x00\x14\x10\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\xFF\xDA\x00\x0C\x03\x01\x00\x02\x11\x03\x11\x00\x3F\x00\x00\x00\x00"
        temp_file.write(jpeg_data)
        temp_file.rewind

        attachment.data.attach(
          io: temp_file,
          filename: 'test_image.jpg',
          content_type: 'image/jpeg'
        )
        attachment.content_type = 'image/jpeg'
      end
    end

    trait :with_pdf do
      after(:build) do |attachment|
        temp_file = Tempfile.new(['test_pdf', '.pdf'])
        temp_file.write("%PDF-1.4\n1 0 obj\n<<\n/Type /Catalog\n/Pages 2 0 R\n>>\nendobj\n")
        temp_file.rewind

        attachment.data.attach(
          io: temp_file,
          filename: 'test_document.pdf',
          content_type: 'application/pdf'
        )
        attachment.content_type = 'application/pdf'
      end
    end

    trait :with_other_file do
      after(:build) do |attachment|
        temp_file = Tempfile.new(['test_doc', '.doc'])
        temp_file.write("fake doc content")
        temp_file.rewind

        attachment.data.attach(
          io: temp_file,
          filename: 'test_document.doc',
          content_type: 'application/msword'
        )
        attachment.content_type = 'application/msword'
      end
    end

    trait :without_file do
      after(:build) do |attachment|
        # Don't attach any file
        attachment.data.purge if attachment.data.attached?
      end
    end
  end
end