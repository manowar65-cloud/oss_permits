// Place your application-specific JavaScript functions and classes here
// This file is automatically included by javascript_include_tag :defaults

//= require timepicker-addon
//= require today_index
//= require layouts_application
//= require documents_form
//= require tickets_form
//= require permits_footer
//= require permits_electric_form.js
//= require permits_plumbing_form.js
//= require leaflet_fallback
//= require inspections_form
//= require search_form
//= require electric_form
//= require workflow_form
//= require payments

// Handle Home button in popup windows — close this window only.
document.addEventListener('click', function(e) {
  var homeLink = e.target.closest('.home-link');
  if (homeLink && (window.opener || /_window$/.test(window.name))) {
    e.preventDefault();
    try { window.close(); } catch (err) {}
  }
});


//= require cofos_form.js
//= require layouts_application_inspections.js


// Flash Notices





$(function(){ // &lt;&lt;JQUERY after dom is loaded event
// hide our container div
$("#flash").hide();
// grab flash message from our div
var flashMessage = $("#flash").html()
flashMessage = $.trim(flashMessage) 
// call our flash display function
if(flashMessage != "")
{
notify(flashMessage);

}
});

// Generic toggle function for collapsible sections
function setupToggle(buttonId, sectionId) {
  $('#' + buttonId).click(function() {
    $('#' + sectionId).toggle('fast', function() {
      if ($('#' + sectionId).is(':visible')) {
        $('#' + buttonId).val('-');
        $('#' + buttonId).attr('aria-expanded', 'true');
        $('#' + sectionId).attr('aria-hidden', 'false');
      } else {
        $('#' + buttonId).val('+');
        $('#' + buttonId).attr('aria-expanded', 'false');
        $('#' + sectionId).attr('aria-hidden', 'true');
      }
    });
  });
}

// Initialize all toggles
$(document).ready(function() {
  setupToggle('toggleButton', 'permits');
  setupToggle('toggleButton1', 'electric_permits');
  setupToggle('toggleButton2', 'inspections');
  setupToggle('toggleButton3', 'documents');
  setupToggle('toggleButton4', 'plumbing_permits');
  setupToggle('toggleButton5', 'cofos');
  setupToggle('toggleButton6', 'attachments');
  setupToggle('toggleButton7', 'maps');
   setupToggle('toggleButton8', 'inspections');
  setupToggle('toggleButton9', 'tickets');
});

//Nested forms in Plumbing/Gas and Building Permits

function remove_fields(link) {
    console.log("remove_fields called");
    $(link).prev("input[type=hidden]").val("1");
    $(link).closest(".fields").hide();
    console.log("row hidden");
}

function add_fields(link, association) {
    console.log("add_fields called");
    var content = $(link).data('content');
    console.log("raw content:", content);
    var new_id = new Date().getTime();
    var regexp = new RegExp("new_" + association, "g");
    content = content.replace(/<!--.*?-->/g, '').trim();
    console.log("content after clean:", content);
    var cleanedContent = content.replace(regexp, new_id);
    console.log("cleaned content:", cleanedContent);
    $(link).closest("tr").before(cleanedContent);
    console.log("row added");
}

$(document).on('click', '.add_fields_link', function(e) {
    e.preventDefault();
    var link = this;
    var association = $(link).data('association');
    add_fields(link, association);
});

$(document).on('click', '.remove_fields_link', function(e) {
    e.preventDefault();
    remove_fields(this);
});


// Jquery Calendar
//



// Handler for Electric License Number (Contractor 1)
jQuery(function(){
  $("#electric_License_Number").bind("blur", function() {
    $("#electric_License_Number").addClass("loading"); // show the spinner
    var form = $("#permit_edit"); // grab the form wrapping the search bar.
    var permitId = form.data("permit-id") || form.find("input[name*='permit_id']").val() || "new";
    var url = permitId === "new" ? "/permits/contractor_update" : "/permits/" + permitId + "/contractor_update"; // live_search action.
    var formData = form.serialize(); // grab the data in the form  
    $.get(url, formData, function(html) { // perform an AJAX get
      $("#electric_License_Number").removeClass("loading"); // hide the spinner
      $(".contractor_update").html(html); // replace the "results" div with the results
      var biz = $(".contractor_update").find("[data-business-number]");
      if (biz.length && biz.attr("data-business-number")) {
        $("#electric_Business_License_Class").val(biz.attr("data-business-class") || "");
        $("#electric_Business_License_Number").val(biz.attr("data-business-number") || "");
      }
    }).fail(function() {
      $("#electric_License_Number").removeClass("loading");
    });
  });
});




// Disabled - causing conflicts
// jQuery(function(){
//   // Handler for Electrician 2
//   $("#electric_License_Number_Two").bind("blur", function() {
//     // Only trigger if the field is enabled (not disabled)
//     if (!$(this).prop("disabled")) {
//       $("#electric_License_Number_Two").addClass("loading"); // show the spinner
//       var url = "/permits/licensenumber2_update"; // construct the correct URL
//       var formData = $("#permit_edit").serialize(); // grab the data in the form
//       $.get(url, formData, function(html) { // perform an AJAX get
//         $("#electric_License_Number_Two").removeClass("loading"); // hide the spinner
//         $(".licensenumber2_update").html(html); // replace the "results" div with the results
//       });
//     }
//   });
// });
// Handler for Electrician 2
//jQuery(function(){
//  $("#electric_License_Number_Two").bind("blur", function() {
//  $("#electric_License_Number_Two").addClass("loading"); // show the spinner
// var form = $("#permit_edit"); // grab the form wrapping the search bar.
//  var url = "/permits/${permitId}/licensenumber2_update"; // live_search action.
//  var formData = form.serialize(); // grab the data in the form  
//  $.get(url, formData, function(html) { // perform an AJAX get
//    $("#electric_License_Number_Two").removeClass("loading"); // hide the spinner
//    $(".licensenumber2_update").html(html); // replace the "results" div with the results
//    });
//   }); 
//  });

// Handler for Building Contractor
jQuery(function(){
  $("#building_Contractor_License").bind("blur", function() {
    $("#building_Contractor_License").addClass("loading"); // show the spinner
    var form = $("#permit_edit"); // grab the form wrapping the search bar.
    var permitId = form.data("permit-id") || form.find("input[name*='permit_id']").val() || "new";
    var url = permitId === "new" ? "/permits/contractor_update" : "/permits/" + permitId + "/contractor_update"; // live_search action.
    var formData = form.serialize(); // grab the data in the form
    $.get(url, formData, function(html) { // perform an AJAX get
      $("#building_Contractor_License").removeClass("loading"); // hide the spinner
      $(".contractor_update").html(html); // replace the "results" div with the results
    }).fail(function() {
      $("#building_Contractor_License").removeClass("loading");
      $(".contractor_update").html("");
  });
});
});



// Handler for Electric Contractor 2
jQuery(function(){
  $("#electric_License_Number_Two").bind("blur", function() {
    $("#electric_License_Number_Two").addClass("loading"); // show the spinner
    var form = $("#permit_edit"); // grab the form wrapping the search bar.
    var permitId = form.data("permit-id") || form.find("input[name*='permit_id']").val() || "new";
    var url = permitId === "new" ? "/permits/contractor_update2" : "/permits/" + permitId + "/contractor_update2"; // live_search action.
    var formData = form.serialize(); // grab the data in the form
    $.get(url, formData, function(html) { // perform an AJAX get
      $("#electric_License_Number_Two").removeClass("loading"); // hide the spinner
      $(".contractor_update2").html(html); // replace the "results" div with the results
    }).fail(function() {
      $("#electric_License_Number_Two").removeClass("loading");
      $(".contractor_update2").html("");
  });
});
});

// Handler for Plumbing / Gas contractor
jQuery(function(){
  $("#plumbing_Plumber_License_Number").bind("blur", function() {
    $("#plumbing_Plumber_License_Number").addClass("loading");
    var form = $("#permit_edit");
    var formData = form.serialize();
    $.get("/permits/contractor_update3", formData, function(html) {
      $("#plumbing_Plumber_License_Number").removeClass("loading");
      $(".contractor_update").html(html);
    }).fail(function() {
      $("#plumbing_Plumber_License_Number").removeClass("loading");
      $(".contractor_update").html("");
    });
  });
});

function bindBuildingLicenseLookup(fieldSelector, path, targetSelector) {
  $(document).on("blur", fieldSelector, function() {
    var $field = $(this);
    var form = $("#permit_edit");
    var value = ($field.val() || "").toString().trim();
    if (!form.length || !value) {
      $(targetSelector).empty();
      return;
    }
    $field.addClass("loading");
    $.get(path, form.serialize(), function(html) {
      $field.removeClass("loading");
      if (html && /app-header|Permits Management System/.test(html)) {
        $(targetSelector).empty();
        return;
      }
      $(targetSelector).html(html || "");
    }).fail(function() {
      $field.removeClass("loading");
      $(targetSelector).empty();
    });
  });
}

bindBuildingLicenseLookup("#building_Architect_License", "/permits/architect_update", ".architect_update");
bindBuildingLicenseLookup("#building_HIC", "/permits/hic_update", ".hic_update");
bindBuildingLicenseLookup("#building_General_Contractor", "/permits/general_update", ".general_update");
bindBuildingLicenseLookup("#building_Engineer_One", "/permits/engineer_one_update", ".engineer_one_update");
bindBuildingLicenseLookup("#building_Engineer_Two", "/permits/engineer_two_update", ".engineer_two_update");
bindBuildingLicenseLookup("#building_Engineer_Three", "/permits/engineer_three_update", ".engineer_three_update");
bindBuildingLicenseLookup("#building_Engineer_Four", "/permits/engineer_four_update", ".engineer_four_update");
bindBuildingLicenseLookup("#building_Engineer_Five", "/permits/engineer_five_update", ".engineer_five_update");
bindBuildingLicenseLookup("#building_Engineer_Six", "/permits/engineer_six_update", ".engineer_six_update");






// Handler for Document Types
jQuery(function(){
  $("#document_DocType").bind("change", function() {
  $("#document_DocType").addClass("loading"); // show the spinner
  var form = $("#document_edit"); // grab the form wrapping the search bar.
  var url = "/documents/body"; // live_search action.
  var formData = form.serialize(); // grab the data in the form
  $.get(url, formData, function(html) { // perform an AJAX get
    $("#document_DocType").removeClass("loading"); // hide the spinner
    $("#doc_body").html(html); // replace the "results" div with the results
  });
});
});



// Handler for Reports Permit Fees
jQuery(function(){
  $("#permit").bind("change", function() {
  $("#permit").addClass("loading"); // show the spinner
  var form = $("#enter_payment"); // grab the form wrapping the search bar.
  var url = "/reports/permit_fee"; // live_search action.
  var formData = form.serialize(); // grab the data in the form
  $.get(url, formData, function(html) { // perform an AJAX get
    $("#permit").removeClass("loading"); // hide the spinner
    $("#permit_fee").html(html); // replace the "results" div with the results
  });
});
});



// Handler for Reports Search_By
jQuery(function(){
  $("#type").bind("change", function() {
  $("#type").addClass("loading"); // show the spinner
  var form = $("#report_search"); // grab the form wrapping the search bar.
  var url = "/reports/search_by"; // live_search action.
  var formData = form.serialize(); // grab the data in the form
  $.get(url, formData, function(html) { // perform an AJAX get
    $("#type").removeClass("loading"); // hide the spinner
    $("#search_by").html(html); // replace the "results" div with the results
  });
});
});
// Handler for Reports Sort
jQuery(function(){
  $("#search_by").bind("change", function() {
  $("#search_by").addClass("loading"); // show the spinner
  var form = $("#report_search"); // grab the form wrapping the search bar.
  var url = "/reports/search_by"; // live_search action.
  var formData = form.serialize(); // grab the data in the form
  $.get(url, formData, function(html) { // perform an AJAX get
    $("#search_by").removeClass("loading"); // hide the spinner
    $("#sort").html(html); // replace the "results" div with the results
  });
});
});

// Handler for Tickets Users
jQuery(function(){
  $("#ticket_Department").bind("change", function() {
  $("#ticket_Department").addClass("loading"); // show the spinner
  var form = $("#ticket_edit"); // grab the form wrapping the search bar.
  var url = "/tickets/user_list"; // live_search action.
  var formData = form.serialize(); // grab the data in the form
  $.get(url, formData, function(html) { // perform an AJAX get
    $("#ticket_Department").removeClass("loading"); // hide the spinner
    $("#ticket_Inspector").html(html); // replace the "results" div with the results
  });
});
});

//DateTime picker - now uses inspections_form.js for work hours and slot duration

// Legacy datetimepicker for other pages
// 
// $(function (){  
// $('#inspection_ApptStart1').datetimepicker({ 
//   preset: 'datetime',
//   ampm:true,
//   stepMinute:15,
//   dateFormat: 'yy-mm-dd',
//   timeFormat: 'hh:mm TT'
// });
// });

$(function (){  
$('#inspection_ApptStart1').datetimepicker({ 
	preset: 'datetime',
	ampm:true,
	stepMinute:15,
	dateFormat: 'yy-mm-dd',
    timeFormat: 'hh:mm TT'
    });
});

$(function (){  
$('#inspection_ApptEnd1').datetimepicker({
	preset: 'datetime',
	ampm:true,
	stepMinute:15,
	dateFormat: 'yy-mm-dd',
    timeFormat: 'hh:mm TT'
    });
});
//Date picker   

$(function (){  
    $('#electric_Entry_Date').datepicker({ dateFormat: 'yy-mm-dd' });

});
$(function (){
    $('#electric_Work_to_Start').datepicker({ dateFormat: 'yy-mm-dd' });

});

  
$(function (){
    $('#building_Entry_Date').datepicker({ dateFormat: 'yy-mm-dd' });
   
});
$(function (){
    $('#plumbing_Entry_Date').datepicker({ dateFormat: 'yy-mm-dd' });

});
$(function (){
    $('#document_Entry_Date').datepicker({ dateFormat: 'yy-mm-dd' });

});

$(function (){
    $('#document_Due_Date').datepicker({ dateFormat: 'yy-mm-dd' });

});
$(function (){
    $('#document_Date_of_Notice').datepicker({ dateFormat: 'yy-mm-dd' });

});

$(function (){
    $('#certinspection_Date_Issued').datepicker({ dateFormat: 'yy-mm-dd' });

});

$(function (){
    $('#certinspection_Date_Expires').datepicker({ dateFormat: 'yy-mm-dd' });

});

$(function (){
    $('#certinspection_Inspection_Date').datepicker({ dateFormat: 'yy-mm-dd' });

});


$(function (){
    $('#ticket_Entry_Date').datepicker({ dateFormat: 'yy-mm-dd' });

});
$(function (){
    $('#ticket_Date_of_Notice').datepicker({ dateFormat: 'yy-mm-dd' });

});
$(function (){
    $('#ticket_Due_Date').datepicker({ dateFormat: 'yy-mm-dd' });

});

$(function (){
    $('#from').datepicker({ changeYear: true , dateFormat: 'yy-mm-dd' });

});
$(function (){
    $('#to').datepicker({ changeYear: true , dateFormat: 'yy-mm-dd' });

});



// Popup windows - now open in separate windows instead of tabs
// Store parent reference in sessionStorage for popup access
jQuery(function(){
  // Helper to store parent reference
  function openPopup(url, name) {
    var pw = window.open(url, name, 'width=1200,height=800,scrollbars=yes,resizable=yes');
    if (pw) {
      // Store parent reference in sessionStorage for the popup to access
      try {
        sessionStorage.setItem('parentWindow', JSON.stringify({href: window.location.href, name: window.name}));
      } catch(e) {}
    }
    return pw;
  }

  window.applyContractorToPermit = function(data) {
    if (!data) { return; }
    var slot = data.slot || "applicant";
    function setVal(id, val) {
      var el = document.getElementById(id);
      if (!el || val == null || val === "") { return; }
      el.value = val;
      if (window.jQuery) { jQuery(el).trigger("change").trigger("blur"); }
    }
    if (slot === "applicant") {
      setVal("electric_License_Class", data.licenseClass);
      setVal("electric_License_Number", data.licenseNumber);
      setVal("electric_Business_License_Class", data.businessClass);
      setVal("electric_Business_License_Number", data.businessNumber);
    } else if (slot === "licensee") {
      setVal("electric_License_Class_Two", data.licenseClass);
      setVal("electric_License_Number_Two", data.licenseNumber);
    } else if (slot === "plumber") {
      setVal("plumbing_Plumber_License_Type", data.licenseClass);
      setVal("plumbing_Plumber_License_Number", data.licenseNumber);
    } else if (slot === "building") {
      setVal("building_License_Class", data.licenseClass);
      setVal("building_Contractor_License", data.licenseNumber);
    } else if (slot === "business") {
      setVal("electric_Business_License_Class", data.licenseClass);
      setVal("electric_Business_License_Number", data.licenseNumber);
    }
  };

  $(document).on("click", ".js-select-contractor", function(e) {
    e.preventDefault();
    var btn = this;
    var payload = {
      slot: btn.getAttribute("data-slot"),
      licenseClass: btn.getAttribute("data-class"),
      licenseNumber: btn.getAttribute("data-number"),
      businessClass: btn.getAttribute("data-business-class"),
      businessNumber: btn.getAttribute("data-business-number")
    };
    if (window.opener && !window.opener.closed && window.opener.applyContractorToPermit) {
      window.opener.applyContractorToPermit(payload);
      window.opener.focus();
      window.close();
    }
  });

  // Contractor popup — always a new window from the permit (which is itself a
  // popup). Navigating in-place would replace the permit; Select would then
  // close that permit window. View/edit from the contractor list stay here.
  $(document).on("click", "a.contractor_popup", function(e) {
    e.preventDefault();
    if (window.name === "contractor_window") {
      window.location.href = this.href;
    } else {
      openPopup(this.href, "contractor_window");
    }
  });

  // Permit popup
  $('.permit_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'permit_window');
    }
  });

  $(document).on("click", "a.receipt_popup", function(e) {
    e.preventDefault();
    if (window.name === "receipt_window") {
      window.location.href = this.href;
    } else {
      openPopup(this.href, "receipt_window");
    }
  });

  $(document).on("click", ".js-close-window", function(e) {
    e.preventDefault();
    try { window.close(); } catch (err) {}
  });

  $(document).on("click", ".js-back-or-href", function(e) {
    e.preventDefault();
    var href = this.getAttribute("data-href");
    if (window.history.length > 1) {
      window.history.back();
    } else if (href) {
      window.location.href = href;
    }
  });

  // View Files popup
  $('.view_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'view_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });

  // Inspection popup
  $('#inspection_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'inspection_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });
  $('.inspection_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'inspection_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });

  // Cofo popup
  $('.cofo_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'cofo_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });

  // CI popup
  $('.ci_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'ci_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });

  // DOC popup
  $('.doc_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'doc_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });

  // Attachment popup
  $('.attach_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'attach_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });

  // Doc-type popup
  $('.doc-type_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'doctype_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });

  // Ticket popup
  $('.ticket_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'ticket_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });

  // Additional popup classes
  $('.certinspection_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'certinspection_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });
  $('.document_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'document_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });
  window.showAppNotice = function(title, message) {
    var modalEl = document.getElementById('appNoticeModal');
    var titleEl = document.getElementById('appNoticeModalTitle');
    var bodyEl = document.getElementById('appNoticeModalBody');
    if (titleEl) { titleEl.textContent = title || 'Notice'; }
    if (bodyEl) { bodyEl.textContent = message || ''; }
    if (modalEl && window.bootstrap && bootstrap.Modal) {
      bootstrap.Modal.getOrCreateInstance(modalEl).show();
      return;
    }
    window.alert(message);
  };

  $('.ci_due_check').click(function(e) {
    e.preventDefault();
    var href = this.href;
    var download = this.classList.contains('ci_due_download');
    var sep = href.indexOf('?') >= 0 ? '&' : '?';
    fetch(href + sep + 'check=1', {
      headers: { 'Accept': 'application/json', 'X-Requested-With': 'XMLHttpRequest' },
      credentials: 'same-origin'
    }).then(function(res) {
      if (!res.ok) throw new Error('check failed');
      return res.json();
    }).then(function(data) {
      if (!data.due) {
        window.showAppNotice('Certificate Inspections', data.message || 'None due this month.');
        return;
      }
      if (download) {
        window.location.href = href;
        return;
      }
      if (window.opener) {
        window.location.href = href;
      } else {
        openPopup(href, 'report_window');
      }
    }).catch(function() {
      window.showAppNotice('Certificate Inspections', 'Could not check what is due this month.');
    });
  });
  $('.report_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'report_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });
  $('.admin_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'admin_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });
  $('.assessor_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'assessor_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });
  $('.today_popup').click(function(e) {
    e.preventDefault();
    if (window.opener) {
      window.location.href = this.href;
    } else {
      openPopup(this.href, 'today_window', 'width=1200,height=800,scrollbars=yes,resizable=yes');
    }
  });
});


// Get Building Permit Fee  -- Older JS Format maybe change to JQuery!!!
function getfee(f) {


var my_fee
var total_cost
var my_class =  document.getElementById("building_Use_Group").value
var building_r_minimum = document.getElementById("building_r_minimum").value
var building_c_minimum = document.getElementById("building_c_minimum").value
var building_cost =  document.getElementById("building_Building_Cost").value
var electrical_cost =  document.getElementById("building_Electrical_Cost").value
var plumbing_cost =  document.getElementById("building_Plumbing_Cost").value
var mechanical_fire_cost =  document.getElementById("building_Mechanical_Fire_Cost").value
var mechanical_hvac_cost =  document.getElementById("building_Mechanical_Hvac_Cost").value

 var b = building_cost * 1;
 var e = electrical_cost *1;
 var p = plumbing_cost * 1;
 var m = mechanical_fire_cost * 1;
 var h = mechanical_hvac_cost * 1;

total_cost = (b+e+p+m+h)

 document.getElementById("building_Cost").value = Math.round(total_cost)


 my_fee= eval( total_cost * document.getElementById("building_multiplier").value / 1000)


 if (my_class == "R-3" || my_class == "R-4")
  {
    if (parseFloat(my_fee) < parseFloat(building_r_minimum))
    {
      my_fee = building_r_minimum
    }
  }
  else
          {
            if (parseFloat(my_fee) < parseFloat(building_c_minimum))
              {
            my_fee = building_c_minimum
              }
          }


document.getElementById("building_Fee").value = Math.round(my_fee)

 getfire(f)
}

// Get Building Permit Mech Fee  -- Older JS Format maybe change to JQuery!!!

function getfire(f) {


var my_fee
var my_class = document.getElementById("building_Use_Group").value


var fire_r_minimum = document.getElementById("fire_r_minimum").value

var fire_c_minimum = document.getElementById("fire_c_minimum").value

my_fee= eval( document.getElementById("building_Cost").value * document.getElementById("fire_multiplier").value / 1000)


 if (my_class == "R-3" || my_class == "R-4")
  {
    if (parseFloat(my_fee) < parseFloat(fire_r_minimum))
    {
      my_fee = fire_r_minimum
    }
  }
  else
          {
        if (parseFloat(my_fee) < parseFloat(fire_c_minimum))
         { my_fee = fire_c_minimum}
          }

if (document.getElementById("firebox").checked == true)
      {document.getElementById("building_Fire_Fee").value =Math.round(my_fee)}
      else
      {document.getElementById("building_Fire_Fee").value=0}
}

// Certificate of Occupancy javascript

function checkfinal(f) {

var b_final = new String(document.getElementById("building_finalco").value)
var e_final = new String(document.getElementById("electric_finalco").value)
var p_final = new String(document.getElementById("plumbing_finalco").value)
var e_permit = new String(document.getElementById("electric_permit").value)
var p_permit = new String(document.getElementById("plumbing_permit").value)
/*
alert ( ("cofo_Stipulations").value = "Here" +  b_final + e_final + p_final + document.getElementById("cofo_Final").checked)
*/

 if (e_final != "true")
  {    message1 = " Electrical Permit " + e_permit } else{message1=""}

 if (p_final != "true")
  {    message2 = " Plumbing/Gas Permit "  +p_permit } else{message2=""}

  if (b_final != "true")
  {    message3 = " Building"   } else{message3=""}

  if (b_final != "true" || p_final != "true" || e_final != "true")
      {
        document.getElementById("cofo_Stipulations").value = "Temp CO only because of " + message1  + message2 + message3 + " temp only."
        document.getElementById("cofo_Final").checked = false
        document.getElementById("cofo_Temp").checked = true
      exit
      }
  /* Final Checked */
      if (document.getElementById("cofo_Final").checked == true)
      {    document.getElementById("cofo_Stipulations").value = "Final CO"
      document.getElementById("cofo_Temp").checked = false
      }


 /* Temp Checked */
      if (document.getElementById("cofo_Temp").checked == true)
      {    document.getElementById("cofo_Stipulations").value = "Temp CO"
        document.getElementById("cofo_Final").checked = false
      }

    }
