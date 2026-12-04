require 'rails_helper'

RSpec.describe StripePaymentService, type: :service do
  let(:payment) { create(:payment, amount: 100.00) }

  describe '#enabled?' do
    it 'returns true when PaymentGatewayEnabled is true' do
      Appsetting.delete_all
      create(:appsetting, PaymentGatewayEnabled: true)
      service = described_class.new(payment)
      expect(service.enabled?).to be true
    end

    it 'returns false when PaymentGatewayEnabled is false' do
      Appsetting.delete_all
      create(:appsetting, PaymentGatewayEnabled: false)
      service = described_class.new(payment)
      expect(service.enabled?).to be false
    end

    it 'returns false when no appsetting exists' do
      Appsetting.delete_all
      service = described_class.new(payment)
      expect(service.enabled?).to be false
    end

    it 'enables the gateway when Stripe test keys are in ENV' do
      Appsetting.delete_all
      create(:appsetting, PaymentGatewayEnabled: false)
      previous_pub = ENV['STRIPE_PUBLISHABLE_KEY']
      previous_sec = ENV['STRIPE_SECRET_KEY']
      ENV['STRIPE_PUBLISHABLE_KEY'] = 'pk_test_free'
      ENV['STRIPE_SECRET_KEY'] = 'sk_test_free'
      expect(described_class.new(payment).enabled?).to be true
      expect(described_class.test_keys?).to be true
      expect(described_class.mode).to eq(:test)
    ensure
      previous_pub.nil? ? ENV.delete('STRIPE_PUBLISHABLE_KEY') : ENV['STRIPE_PUBLISHABLE_KEY'] = previous_pub
      previous_sec.nil? ? ENV.delete('STRIPE_SECRET_KEY') : ENV['STRIPE_SECRET_KEY'] = previous_sec
    end
  end

  describe '#test_mode?' do
    it 'returns true when PaymentTestMode is true' do
      Appsetting.delete_all
      create(:appsetting, PaymentTestMode: true)
      service = described_class.new(payment)
      expect(service.test_mode?).to be true
    end

    it 'returns false when PaymentTestMode is false' do
      Appsetting.delete_all
      create(:appsetting, PaymentTestMode: false)
      service = described_class.new(payment)
      expect(service.test_mode?).to be false
    end

    it 'defaults to true when not set' do
      Appsetting.delete_all
      create(:appsetting, PaymentTestMode: nil)
      service = described_class.new(payment)
      expect(service.test_mode?).to be true
    end
  end

  describe '.mock?' do
    it 'is false when official Stripe test keys are set even if STRIPE_MOCK_URL is present' do
      previous_url = ENV['STRIPE_MOCK_URL']
      previous_flag = ENV['ENABLE_STRIPE_MOCK']
      previous_sec = ENV['STRIPE_SECRET_KEY']
      ENV['STRIPE_MOCK_URL'] = 'http://127.0.0.1:12111'
      ENV['ENABLE_STRIPE_MOCK'] = '1'
      ENV['STRIPE_SECRET_KEY'] = 'sk_test_official'
      expect(described_class.mock?).to be false
    ensure
      previous_url.nil? ? ENV.delete('STRIPE_MOCK_URL') : ENV['STRIPE_MOCK_URL'] = previous_url
      previous_flag.nil? ? ENV.delete('ENABLE_STRIPE_MOCK') : ENV['ENABLE_STRIPE_MOCK'] = previous_flag
      previous_sec.nil? ? ENV.delete('STRIPE_SECRET_KEY') : ENV['STRIPE_SECRET_KEY'] = previous_sec
    end
  end

  describe '#create_payment_intent' do
    context 'when payment gateway is disabled' do
      it 'returns nil' do
        Appsetting.delete_all
        create(:appsetting, PaymentGatewayEnabled: false)
        service = described_class.new(payment)
        expect(service.create_payment_intent).to be_nil
      end
    end

    context 'when payment gateway is enabled but Stripe not configured' do
      it 'returns nil' do
        Appsetting.delete_all
        create(:appsetting, PaymentGatewayEnabled: true)
        ENV.delete('STRIPE_SECRET_KEY')
        service = described_class.new(payment)
        expect(service.create_payment_intent).to be_nil
      end
    end
  end

  describe '#retrieve_payment_intent' do
    context 'when gateway is disabled' do
      it 'returns nil' do
        create(:appsetting, PaymentGatewayEnabled: false)
        service = described_class.new(payment)
        expect(service.retrieve_payment_intent('pi_xxx')).to be_nil
      end
    end

    context 'when intent_id is nil' do
      it 'returns nil' do
        service = described_class.new(payment)
        expect(service.retrieve_payment_intent).to be_nil
      end
    end
  end

  describe '#confirm_payment_intent' do
    context 'when gateway is disabled' do
      it 'returns nil' do
        create(:appsetting, PaymentGatewayEnabled: false)
        service = described_class.new(payment)
        expect(service.confirm_payment_intent('pi_xxx')).to be_nil
      end
    end
  end

  describe '#handle_payment_result' do
    let(:service) { described_class.new(payment) }

    context 'when payment succeeded' do
      let(:stripe_intent) { double('Stripe::PaymentIntent', id: 'pi_xxx', status: 'succeeded') }

      before do
        allow(payment).to receive(:mark_completed)
        allow(service).to receive(:trigger_workflow_transition)
      end

      it 'marks payment as completed' do
        service.handle_payment_result(stripe_intent)
        expect(payment).to have_received(:mark_completed).with('pi_xxx')
      end

      it 'triggers workflow transition' do
        service.handle_payment_result(stripe_intent)
        expect(service).to have_received(:trigger_workflow_transition)
      end
    end

    context 'when payment is processing' do
      let(:stripe_intent) { double('Stripe::PaymentIntent', status: 'processing') }

      before do
        allow(payment).to receive(:mark_processing)
      end

      it 'marks payment as processing' do
        service.handle_payment_result(stripe_intent)
        expect(payment).to have_received(:mark_processing)
      end
    end

    context 'when payment requires payment method' do
      let(:stripe_intent) { double('Stripe::PaymentIntent', status: 'requires_payment_method') }

      it 'returns intent without marking payment' do
        result = service.handle_payment_result(stripe_intent)
        expect(result).to eq(stripe_intent)
      end
    end

    context 'when payment is canceled' do
      let(:stripe_intent) { double('Stripe::PaymentIntent', status: 'canceled') }

      before do
        allow(payment).to receive(:mark_failed)
      end

      it 'marks payment as failed' do
        service.handle_payment_result(stripe_intent)
        expect(payment).to have_received(:mark_failed).with('Payment canceled')
      end
    end
  end

  describe '#refund_payment' do
    context 'when gateway is disabled' do
      it 'returns nil' do
        create(:appsetting, PaymentGatewayEnabled: false)
        service = described_class.new(payment)
        expect(service.refund_payment(payment_intent_id: 'pi_xxx')).to be_nil
      end
    end
  end

  describe '.get_publishable_key' do
    around do |example|
      keys = %w[STRIPE_PUBLISHABLE_KEY STRIPE_SECRET_KEY STRIPE_WEBHOOK_SECRET]
      previous = keys.index_with { |k| ENV[k] }
      keys.each { |k| ENV.delete(k) }
      example.run
    ensure
      previous.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
    end

    it 'returns the publishable key from ENV, not Appsettings' do
      create(:appsetting, StripePublishableKey: 'pk_from_db')
      ENV['STRIPE_PUBLISHABLE_KEY'] = 'pk_test_env'
      expect(described_class.get_publishable_key).to eq('pk_test_env')
    end

    it 'ignores keys stored on Appsetting' do
      create(:appsetting, StripePublishableKey: 'pk_from_db')
      expect(described_class.get_publishable_key).to be_nil
    end

    it 'returns nil when not configured' do
      Appsetting.delete_all
      expect(described_class.get_publishable_key).to be_nil
    end
  end

  describe '.get_secret_key' do
    around do |example|
      previous = ENV['STRIPE_SECRET_KEY']
      ENV.delete('STRIPE_SECRET_KEY')
      example.run
    ensure
      previous.nil? ? ENV.delete('STRIPE_SECRET_KEY') : ENV['STRIPE_SECRET_KEY'] = previous
    end

    it 'returns the secret key from ENV' do
      create(:appsetting, StripeSecretKey: 'sk_from_db')
      ENV['STRIPE_SECRET_KEY'] = 'sk_test_env'
      expect(described_class.get_secret_key).to eq('sk_test_env')
    end

    it 'returns nil when not configured' do
      Appsetting.delete_all
      expect(described_class.get_secret_key).to be_nil
    end
  end

  describe '#create_payment_intent with a stubbed Stripe client' do
    around do |example|
      previous = ENV['STRIPE_SECRET_KEY']
      ENV['STRIPE_SECRET_KEY'] = 'sk_test_stub'
      example.run
    ensure
      previous.nil? ? ENV.delete('STRIPE_SECRET_KEY') : ENV['STRIPE_SECRET_KEY'] = previous
    end

    it 'stores the intent id without calling Stripe over the network' do
      Appsetting.delete_all
      create(:appsetting, PaymentGatewayEnabled: true)
      intent = double('Stripe::PaymentIntent', id: 'pi_stub_123')
      allow(Stripe::PaymentIntent).to receive(:create).and_return(intent)

      described_class.new(payment).create_payment_intent(return_url: 'http://example.test/return')
      expect(payment.reload.stripe_payment_intent_id).to eq('pi_stub_123')
      expect(Stripe::PaymentIntent).to have_received(:create).with(
        hash_including(automatic_payment_methods: { enabled: true })
      )
      expect(Stripe::PaymentIntent).to have_received(:create).with(hash_not_including(:return_url))
    end

    it 'does not send return_url to Stripe and records the API error' do
      Appsetting.delete_all
      create(:appsetting, PaymentGatewayEnabled: true)
      allow(Stripe::PaymentIntent).to receive(:create).and_raise(
        Stripe::InvalidRequestError.new('Received unknown parameter: return_url', 'return_url')
      )
      service = described_class.new(payment)
      expect(service.create_payment_intent(return_url: 'http://example.test/return')).to be_nil
      expect(service.last_error).to include('return_url')
    end
  end
end
