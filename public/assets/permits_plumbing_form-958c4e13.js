// Plumbing permit form JavaScript
$(document).ready(function() {
    // Calculate fee on page load if values exist
    calculatePlumbingFee();

    $("#plumbing_job_cost").on("change", function() {
        calculatePlumbingFee();
    });
    $("#plumbing_Occupancy_Type").on("change", function() {
        calculatePlumbingFee();
    });

    // Bind contractor lookup events
    $("#plumbing_Plumber_License_Number, #plumbing_Plumber_License_Type").on("blur", function() {
        lookupPlumbingContractor();
    });
});

function calculatePlumbingFee() {
    console.log("calculatePlumbingFee called");
    var jobCost = parseFloat(document.getElementById("plumbing_job_cost").value) || 0;
    var buildingCost = parseFloat(document.getElementById("plumbing_building_cost").value) || 0;
    var multiplier = parseFloat(document.getElementById("plumbing_multiplier").value) || 0;
    var occupancy = document.getElementById("plumbing_Occupancy_Type").value;
    var minFee = (occupancy === "Residential") ? 50 : 100;

    console.log("Plumbing - jobCost:", jobCost, "buildingCost:", buildingCost, "multiplier:", multiplier, "occupancy:", occupancy, "minFee:", minFee);

    // Use building cost if available, otherwise job cost
    var cost = buildingCost > 0 ? buildingCost : jobCost;
    var fee = cost * multiplier / 1000;

    // Apply minimum fee
    fee = Math.max(fee, minFee);

    console.log("Plumbing - calculated fee:", fee);
    document.getElementById("plumbing_Fee").value = Math.round(fee);
}

function lookupPlumbingContractor() {
    var licenseNumber = $("#plumbing_Plumber_License_Number").val();
    var licenseClass = $("#plumbing_Plumber_License_Type").val();

    if (licenseNumber && licenseClass) {
        console.log("Looking up plumbing contractor:", licenseNumber, licenseClass);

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
                    updatePlumbingContractorDisplay(data.contractor);
                } else {
                    clearPlumbingContractorDisplay();
                }
            },
            error: function(xhr, status, error) {
                console.error("Contractor lookup failed:", error);
                clearPlumbingContractorDisplay();
            }
        });
    } else {
        clearPlumbingContractorDisplay();
    }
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