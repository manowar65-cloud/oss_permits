// Plumbing permit form JavaScript
function plumbingFieldValue(id) {
    var el = document.getElementById(id);
    if (!el) { return 0; }
    var n = parseFloat(el.value);
    return isNaN(n) ? 0 : n;
}

function calculatePlumbingFee() {
    var jobCost = plumbingFieldValue("plumbing_Building_Cost");
    var multiplier = plumbingFieldValue("plumbing_multiplier");
    var occupancyEl = document.getElementById("plumbing_Occupancy_Type");
    var occupancy = occupancyEl ? occupancyEl.value : "Residential";
    var rMin = plumbingFieldValue("plumbing_r_minimum") || 50;
    var cMin = plumbingFieldValue("plumbing_c_minimum") || 100;
    var minFee = (occupancy === "Residential") ? rMin : cMin;
    var fee = Math.max(jobCost * multiplier / 1000, minFee);
    var feeEl = document.getElementById("plumbing_Fee");
    if (feeEl) { feeEl.value = Math.round(fee); }
}

$(document).on("input change", ".js-plumbing-fee, #plumbing_Occupancy_Type", calculatePlumbingFee);
$(document).ready(calculatePlumbingFee);

$(document).on("blur change", "#plumbing_Plumber_License_Number, #plumbing_Plumber_License_Type", function() {
    lookupPlumbingContractor();
});

function lookupPlumbingContractor() {
    var licenseNumber = $("#plumbing_Plumber_License_Number").val();
    var licenseClass = $("#plumbing_Plumber_License_Type").val();
    var form = $("#permit_edit");

    if (!(licenseNumber && licenseClass)) {
        clearPlumbingContractorDisplay();
        return;
    }

    $.get("/permits/contractor_update3", form.serialize(), function(html) {
        $(".contractor_update").html(html);
    }).fail(function() {
        clearPlumbingContractorDisplay();
    });
}

function updatePlumbingContractorDisplay(contractor) {
    
    // Create contractor info HTML in single row format like show/edit views
    var contractorHtml = '<tr>' +
                        '<td>' + (contractor.name || '') + '</td>' +
                        '<td>' + (contractor.firm || '') + '</td>' +
                        '<td>' + (contractor.address || '') + ' ' + (contractor.city || '') + ' ' + (contractor.state || '') + ' ' + (contractor.zip || '') + '</td>' +
                        '<td>' + (contractor.phone || '') + '</td>' +
                        '<td>' + (contractor.type || '') + '</td>' +
                        '<td>' + (contractor.certificate || '') + '</td>' +
                        '<td>' + (contractor.expiration_date || '') + '</td>' +
                        '<td>' + (contractor.email || '') + '</td>' +
                        '<td>' + (contractor.security_license || '') + '</td>' +
                        '</tr>';

    // Update the contractor display table
    $(".contractor_update").html('<table id="newspaper-a"><tbody>' + contractorHtml + '</tbody></table>');
}

function clearPlumbingContractorDisplay() {
    $(".contractor_update").html('');
}

function remove_fields(link) {
    $(link).prev("input[type=hidden]").val("1");
    $(link).closest(".fields").hide();
}