class Appsetting < ActiveRecord::Base
  has_one_attached :logo

  validates :logo, size: { less_than: 5.megabytes }, if: -> { logo.attached? }
  validates :logo, content_type: { in: ['image/png', 'image/jpeg', 'image/gif'] }, if: -> { logo.attached? }

  before_save :limit_filename_length, if: -> { logo.attached? }

  def payment_expiration_days
    PaymentExpirationDays || 30
  end

  def activity_window_days
    ActivityWindowDays || 60
  end

  def work_start_hour
    super || 9
  end

  def work_end_hour
    super || 17
  end

  def work_days
    super || "1,2,3,4,5"
  end

  def slot_duration_minutes
    super || 30
  end

  def work_days_array
    work_days.split(',').map(&:to_i)
  end

  private

  def limit_filename_length
    if logo.filename.to_s.length > 100
      extension = File.extname(logo.filename.to_s)
      base = File.basename(logo.filename.to_s, extension)[0..95]
      new_filename = "#{base}#{extension}"
      logo.blob.update(filename: new_filename)
    end
  end
end
