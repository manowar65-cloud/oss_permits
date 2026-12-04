class UserMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "noreply@localhost")


  def welcome(name, email)
    @recipients   = email
    @from         = ENV.fetch("MAILER_FROM", "noreply@localhost")
    headers         "Reply-to" => "#{email}"
    @subject      = "Electric Service Request"
    @sent_on      = Time.now
    @content_type = "text/html"

    body[:name]  = name
    body[:email] = email
  end

 def send_event(email, tmpfile)
   
     attachments['inspection.ics'] =  { :mime_type => 'text/calendar',
     :content_type => 'text/calendar',:content=> File.read(tmpfile)}

   mail(
   :to  => "#{email}",
   :subject      => "PermitsOnline Inspection details.",
   :reply_to   =>      "#{email}",
   :date => Time.now,
   :body => "Thanks and have a great day!"
   )
  end

  def send_to_util(email, tmpfile)
   
   attachments['service.pdf'] =  { :mime_type => 'application/pdf',
     :content_type => 'application/pdf',:content=> File.read(tmpfile)}

   mail(
   :to  => "#{email}",
   :subject      => "Electric Service Request for today.",
   :reply_to   =>      "#{email}",
   :date => Time.now,
   :body => "Thanks and have a great day!"
   )
  end
end
