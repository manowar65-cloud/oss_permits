// Building permit form JavaScript
$(document).ready(function() {
    $("#building_Contractor_License, #building_License_Class").on("blur change", function() {
        lookupBuildingContractor();
    });
});

$(document).on("change input", ".js-building-fee", function() {
    calculateBuildingFees(this.form);
});

$(document).on("change", ".js-building-fire", function() {
    calculateBuildingFireFee(this.form);
});

function fieldValue(id) {
    var el = document.getElementById(id);
    if (!el) { return 0; }
    var n = parseFloat(el.value);
    return isNaN(n) ? 0 : n;
}

function setField(id, value) {
    var el = document.getElementById(id);
    if (el) { el.value = value; }
}

function calculateBuildingFees() {
    var useGroup = (document.getElementById("building_Use_Group") || {}).value || "";
    var total = fieldValue("building_Building_Cost") +
        fieldValue("building_Electrical_Cost") +
        fieldValue("building_Plumbing_Cost") +
        fieldValue("building_Mechanical_Fire_Cost") +
        fieldValue("building_Mechanical_Hvac_Cost");

    setField("building_Cost", Math.round(total));
    setField("building_total_cost", Math.round(total));

    var fee = total * fieldValue("building_multiplier") / 1000;
    var minFee = (useGroup === "R-3" || useGroup === "R-4")
        ? fieldValue("building_r_minimum")
        : fieldValue("building_c_minimum");
    if (fee < minFee) { fee = minFee; }
    setField("building_Fee", Math.round(fee));
    calculateBuildingFireFee();
}

function calculateBuildingFireFee() {
    var firebox = document.getElementById("firebox");
    if (!firebox || !firebox.checked) {
        setField("building_Fire_Fee", 0);
        return;
    }

    var useGroup = (document.getElementById("building_Use_Group") || {}).value || "";
    var cost = fieldValue("building_total_cost") || fieldValue("building_Cost");
    var fee = cost * fieldValue("fire_multiplier") / 1000;
    var minFee = (useGroup === "R-3" || useGroup === "R-4")
        ? fieldValue("fire_r_minimum")
        : fieldValue("fire_c_minimum");
    if (fee < minFee) { fee = minFee; }
    setField("building_Fire_Fee", Math.round(fee));
}

function lookupBuildingContractor() {
    var licenseNumber = $("#building_Contractor_License").val();
    var licenseClass = $("#building_License_Class").val();
    var form = $("#permit_edit");

    if (!(licenseNumber && licenseClass)) {
        clearBuildingContractorDisplay();
        return;
    }

    $.get("/permits/contractor_update", form.serialize(), function(html) {
        $(".contractor_update").html(html);
    }).fail(function() {
        clearBuildingContractorDisplay();
    });
}

function updateBuildingContractorDisplay(contractor) {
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

function clearBuildingContractorDisplay() {
    $(".contractor_update").html('');
}