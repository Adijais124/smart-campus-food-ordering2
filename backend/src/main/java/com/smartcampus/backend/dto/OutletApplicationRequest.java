package com.smartcampus.backend.dto;

import jakarta.validation.constraints.*;

/**
 * Form filled by an outlet manager wishing to register their outlet.
 * Submitted to POST /api/outlet-applications (public — no account needed yet).
 */
public class OutletApplicationRequest {

    @NotBlank(message = "Manager name is required")
    @Size(max = 120)
    private String managerName;

    /**
     * Must be a valid email on the campus domain.
     * The campus admin will verify this belongs to the same campus.
     */
    @NotBlank(message = "Manager email is required")
    @Email(message = "Must be a valid email")
    @Size(max = 150)
    private String managerEmail;

    @NotBlank(message = "Outlet name is required")
    @Size(max = 150)
    private String outletName;

    private String outletDescription;

    /** Which campus this outlet belongs to. */
    @NotNull(message = "Campus ID is required")
    private Long campusId;

    @Min(value = 1, message = "Average prep time must be at least 1 minute")
    private int avgPrepTime;

    /**
     * URL of a legal document photo — FSSAI certificate, trade license,
     * or any legally valid document proving outlet legitimacy.
     */
    @NotBlank(message = "License/legal document photo URL is required")
    @Size(max = 500)
    private String licenseDocUrl;

    /** Optional photo of the outlet premises. */
    @Size(max = 500)
    private String outletPhotoUrl;

    // ── Getters / Setters ─────────────────────────────────────────────────────
    public String getManagerName()           { return managerName; }
    public void   setManagerName(String v)   { this.managerName = v; }

    public String getManagerEmail()          { return managerEmail; }
    public void   setManagerEmail(String v)  { this.managerEmail = v; }

    public String getOutletName()            { return outletName; }
    public void   setOutletName(String v)    { this.outletName = v; }

    public String getOutletDescription()         { return outletDescription; }
    public void   setOutletDescription(String v) { this.outletDescription = v; }

    public Long getCampusId()                { return campusId; }
    public void setCampusId(Long v)          { this.campusId = v; }

    public int  getAvgPrepTime()             { return avgPrepTime; }
    public void setAvgPrepTime(int v)        { this.avgPrepTime = v; }

    public String getLicenseDocUrl()             { return licenseDocUrl; }
    public void   setLicenseDocUrl(String v)     { this.licenseDocUrl = v; }

    public String getOutletPhotoUrl()            { return outletPhotoUrl; }
    public void   setOutletPhotoUrl(String v)    { this.outletPhotoUrl = v; }
}