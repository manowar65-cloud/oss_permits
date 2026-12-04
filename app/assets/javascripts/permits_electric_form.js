// Electric permit form JavaScript
function electricFieldValue(id) {
    var el = document.getElementById(id);
    if (!el) { return 0; }
    var n = parseFloat(el.value);
    return isNaN(n) ? 0 : n;
}

function calculateElectricFee() {
    var estimatedValue = electricFieldValue("electric_Estimated_Value");
    var buildingCost = electricFieldValue("electric_building_cost");
    var multiplier = electricFieldValue("electric_multiplier");
    var occupancyEl = document.getElementById("electric_occupancy_type");
    var occupancy = occupancyEl ? occupancyEl.value : "Residential";
    var rMin = electricFieldValue("electric_r_minimum") || 50;
    var cMin = electricFieldValue("electric_c_minimum") || 100;
    var minFee = (occupancy === "Residential") ? rMin : cMin;
    var cost = estimatedValue > 0 ? estimatedValue : buildingCost;
    var fee = Math.max(cost * multiplier / 1000, minFee);
    var feeEl = document.getElementById("electric_Fee");
    if (feeEl) { feeEl.value = Math.round(fee); }
}

$(document).on("input change", "#electric_Estimated_Value, #electric_occupancy_type", calculateElectricFee);
$(document).ready(calculateElectricFee);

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
    // Create contractor info HTML
    var contractorHtml = '<tr><td><b>Name:</b></td><td>' + (contractor.name || '') + '</td></tr>' +
                        '<tr><td><b>Firm:</b></td><td>' + (contractor.firm || '') + '</td></tr>' +
                        '<tr><td><b>Phone:</b></td><td>' + (contractor.phone || '') + '</td></tr>' +
                        '<tr><td><b>Email:</b></td><td>' + (contractor.email || '') + '</td></tr>' +
                        '<tr><td><b>Address:</b></td><td>' + (contractor.address || '') + ', ' + (contractor.city || '') + ', ' + (contractor.state || '') + ' ' + (contractor.zip || '') + '</td></tr>' +
                        '<tr><td><b>License:</b></td><td>' + (contractor.license_number || '') + ' (' + (contractor.license_class || '') + ')</td></tr>';

    // Update the contractor display table
    $(".contractor_update").html('<table id="newspaper-a"><tbody>' + contractorHtml + '</tbody></table>');
}

function clearElectricContractorDisplay() {
    $(".contractor_update").html('');
}