namespace :payments do
  desc "Advance permits that have a completed payment but are still payment_required/approved"
  task process_paid: :environment do
    processed = StripePaymentService.process_completed_payments
    if processed.empty?
      puts "No stuck paid permits."
    else
      processed.each do |payment|
        record = payment.paymentable
        puts "Payment #{payment.payment_number} -> #{record.class}##{record.id} status=#{record.read_status}"
      end
      puts "Advanced #{processed.size} permit(s)."
    end
  end
end
