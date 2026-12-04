// Building permit form JavaScript
$(document).ready(function() {
    // Bind contractor lookup events
    $("#building_Contractor_License").on("blur", function() {
        lookupBuildingContractor();
    });
});

function lookupBuildingContractor() {
    var licenseNumber = $("#building_Contractor_License").val();
    var licenseClass = "Construction Supervisor"; // Building permits use Construction Supervisor

    if (licenseNumber) {
        console.log("Looking up building contractor:", licenseNumber, licenseClass);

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
                    updateBuildingContractorDisplay(data.contractor);
                } else {
                    clearBuildingContractorDisplay();
                }
            },
            error: function(xhr, status, error) {
                console.error("Contractor lookup failed:", error);
                clearBuildingContractorDisplay();
            }
        });
    } else {
        clearBuildingContractorDisplay();
    }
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