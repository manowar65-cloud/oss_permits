// Electric permit form JavaScript
console.log("Electric permit form JavaScript loaded");

$(document).ready(function() {
    console.log("Electric permit form document ready");

    // Calculate fee on page load if values exist
    calculateElectricFee();

    // Bind events for real-time updates
    $("#electric_Estimated_Value").on("input", function() {
        console.log("Estimated value input event triggered");
        calculateElectricFee();
    });

    $("#electric_occupancy_type").on("change", function() {
        console.log("Occupancy type change event triggered");
        calculateElectricFee();
    });

    // Bind contractor lookup events
    $("#electric_License_Number, #electric_License_Class").on("blur", function() {
        lookupElectricContractor();
    });

    console.log("Event bindings completed");
});

function calculateElectricFee() {
    console.log("calculateElectricFee function called");

    var estimatedValue = parseFloat($("#electric_Estimated_Value").val()) || 0;
    var buildingCost = parseFloat($("#electric_building_cost").val()) || 0;
    var multiplier = parseFloat($("#electric_multiplier").val()) || 0;
    var occupancy = $("#electric_occupancy_type").val() || "Residential";
    var rMin = parseFloat($("#electric_r_minimum").val()) || 50;
    var cMin = parseFloat($("#electric_c_minimum").val()) || 100;

    console.log("Values:", {
        estimatedValue: estimatedValue,
        buildingCost: buildingCost,
        multiplier: multiplier,
        occupancy: occupancy,
        rMin: rMin,
        cMin: cMin
    });

    var minFee = (occupancy === "Residential") ? rMin : cMin;

    // Use building cost if available, otherwise estimated value
    var cost = buildingCost > 0 ? buildingCost : estimatedValue;
    var fee = cost * multiplier / 1000;

    // Apply minimum fee
    fee = Math.max(fee, minFee);

    console.log("Calculated fee:", fee);

    $("#electric_Fee").val(Math.round(fee));
    console.log("Fee field updated to:", Math.round(fee));
}

function lookupElectricContractor() {
    var licenseNumber = $("#electric_License_Number").val();
    var licenseClass = $("#electric_License_Class").val();

    if (licenseNumber && licenseClass) {
        console.log("Looking up contractor:", licenseNumber, licenseClass);

        $.ajax({
            url: "/contractors/lookup",
            type: "GET",
            data: {
                license_number: licenseNumber,
                license_class: licenseClass
            },
            dataType: "json",
            success: function(data) {
                if (data.found) {
                    updateElectricContractorDisplay(data.contractor);
                } else {
                    clearElectricContractorDisplay();
                }
            },
            error: function(xhr, status, error) {
                console.error("Contractor lookup failed:", error);
                clearElectricContractorDisplay();
            }
        });
    } else {
        clearElectricContractorDisplay();
    }
}

function updateElectricContractorDisplay(contractor) {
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

function clearElectricContractorDisplay() {
    $(".contractor_update").html('');
}
