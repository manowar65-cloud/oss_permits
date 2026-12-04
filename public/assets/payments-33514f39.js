// Payment Modal Functions

function showPaymentModal(type, id) {
  $('#paymentable_type').val(type);
  $('#paymentable_id').val(id);
  $('#payment_method').val('cash');
  $('#check_number').val('');
  $('#notes').val('');
  $('#override_reason').val('');
  $('#check_number_group').hide();
  $('#override_group').hide();

  $.ajax({
    url: '/payments/lookup',
    data: { type: type, id: id },
    success: function(data) {
      $('#payment-summary').html(data.summary);
      $('#payment_amount').val(data.amount);
      $('#standard_fee').text('$' + parseFloat(data.amount || 0).toFixed(2));
      $('#amount').data('original', data.amount);
      $('#paymentModal').modal('show');
    },
    error: function(xhr) {
      showToast('Error loading payment info: ' + (xhr.responseJSON?.error || 'Unknown error'), 'danger');
      $('#payment-summary').html('<span class="text-danger">Error loading payment information</span>');
      $('#payment_amount').val(0);
      $('#standard_fee').text('$0.00');
    }
  });
}

function submitPayment() {
  var formData = $('#paymentForm').serialize();

  $.ajax({
    url: '/payments/record_payment',
    method: 'POST',
    data: formData,
    success: function(data) {
      if (data.success) {
        $('#paymentModal').modal('hide');
        showToast('Payment recorded successfully! Receipt: ' + data.payment_number, 'success');
        setTimeout(function() { location.reload(); }, 1500);
      } else {
        showToast('Error: ' + data.error, 'danger');
      }
    },
    error: function(xhr) {
      var errorMsg = xhr.responseJSON?.error || 'Error processing payment';
      showToast(errorMsg, 'danger');
    }
  });
}

function showToast(message, type) {
  type = type || 'success';
  var toastId = 'toast-' + Date.now();
  var toastHtml = '<div id="' + toastId + '" class="toast align-items-center text-white bg-' + type + ' border-0" role="alert">' +
    '<div class="d-flex">' +
    '<div class="toast-body">' + message + '</div>' +
    '<button type="button" class="btn-close btn-close-white me-2 m-auto" data-bs-dismiss="toast"></button>' +
    '</div></div>';

  $('#toastContainer').append(toastHtml);
  var toastEl = document.getElementById(toastId);
  var toast = new bootstrap.Toast(toastEl);
  toast.show();
  toastEl.addEventListener('hidden.bs.toast', function() { toastEl.remove(); });
}

// Toggle check number field based on payment method
$(document).on('change', '#payment_method', function() {
  $('#check_number_group').toggle($(this).val() === 'check');
});

// Show/hide override field when amount changes
$(document).on('input', '#payment_amount', function() {
  var original = parseFloat($('#amount').data('original')) || 0;
  var current = parseFloat($(this).val()) || 0;
  $('#override_group').toggle(Math.abs(original - current) > 0.01);
});

// Clear modal state when closed
$(document).on('hidden.bs.modal', '#paymentModal', function() {
  $('#paymentable_type').val('');
  $('#paymentable_id').val('');
  $('#payment-summary').html('<strong>Loading payment information...</strong>');
  $('#payment_amount').val('');
  $('#standard_fee').text('$0.00');
  $('#check_number').val('');
  $('#notes').val('');
  $('#override_reason').val('');
  $('#check_number_group').hide();
  $('#override_group').hide();
});
