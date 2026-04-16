package com.smartcampus.backend.domain;

import jakarta.persistence.*;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import java.time.LocalDateTime;

/**
 * Represents an outlet manager's application to register their outlet
 * on a specific campus.
 *
 * Status flow:  PENDING → APPROVED | REJECTED
 * Re-apply:     Max 3 total attempts tracked by managerEmail.
 *               On APPROVED, the Outlet + Manager User are auto-created.
 *               The outlet starts in PENDING_LAUNCH state — the manager
 *               must add menu items and click "Launch" to go live.
 */
@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
@Entity
@Table(name = "outlet_applications")
public class OutletApplication {

    public static final String STATUS_PENDING  = "PENDING";
    public static final String STATUS_APPROVED = "APPROVED";
    public static final String STATUS_REJECTED = "REJECTED";

    public static final int MAX_ATTEMPTS = 3;

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // ── Manager / applicant info ──────────────────────────────────────────────
    @Column(nullable = false, length = 120)
    private String managerName;

    /** Must be a valid email on the campus domain. */
    @Column(nullable = false, length = 150)
    private String managerEmail;

    // ── Outlet info ───────────────────────────────────────────────────────────
    @Column(nullable = false, length = 150)
    private String outletName;

    @Column(columnDefinition = "TEXT")
    private String outletDescription;

    /** Average prep time in minutes (shown to students on ordering screen). */
    @Column(nullable = false)
    private int avgPrepTime;

    /**
     * URL of a legal license / FSSAI certificate photo or any valid
     * legal document proving the outlet is legitimate.
     */
    @Column(nullable = false, length = 500)
    private String licenseDocUrl;

    /** Optional photo of the outlet premises. */
    @Column(length = 500)
    private String outletPhotoUrl;

    // ── Campus the outlet belongs to ─────────────────────────────────────────
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "campus_id", nullable = false)
    private Campus campus;

    // ── Review tracking ───────────────────────────────────────────────────────
    @Column(nullable = false, length = 20)
    private String status = STATUS_PENDING;

    @Column(columnDefinition = "TEXT")
    private String rejectionReason;

    @Column(nullable = false)
    private int attemptNumber = 1;

    @Column
    private LocalDateTime reviewedAt;

    /** Set to the created Outlet once the application is approved. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "created_outlet_id")
    private Outlet createdOutlet;

    @Column(nullable = false)
    private LocalDateTime createdAt;

    protected OutletApplication() {}

    public OutletApplication(String managerName,
                              String managerEmail,
                              String outletName,
                              String outletDescription,
                              int    avgPrepTime,
                              String licenseDocUrl,
                              String outletPhotoUrl,
                              Campus campus,
                              int    attemptNumber) {
        this.managerName       = managerName;
        this.managerEmail      = managerEmail;
        this.outletName        = outletName;
        this.outletDescription = outletDescription;
        this.avgPrepTime       = avgPrepTime;
        this.licenseDocUrl     = licenseDocUrl;
        this.outletPhotoUrl    = outletPhotoUrl;
        this.campus            = campus;
        this.attemptNumber     = attemptNumber;
        this.createdAt         = LocalDateTime.now();
    }

    // ── Getters ───────────────────────────────────────────────────────────────
    public Long   getId()               { return id; }
    public String getManagerName()      { return managerName; }
    public String getManagerEmail()     { return managerEmail; }
    public String getOutletName()       { return outletName; }
    public String getOutletDescription(){ return outletDescription; }
    public int    getAvgPrepTime()      { return avgPrepTime; }
    public String getLicenseDocUrl()    { return licenseDocUrl; }
    public String getOutletPhotoUrl()   { return outletPhotoUrl; }
    public Campus getCampus()           { return campus; }
    public String getStatus()           { return status; }
    public String getRejectionReason()  { return rejectionReason; }
    public int    getAttemptNumber()    { return attemptNumber; }
    public LocalDateTime getReviewedAt(){ return reviewedAt; }
    public Outlet getCreatedOutlet()    { return createdOutlet; }
    public LocalDateTime getCreatedAt() { return createdAt; }

    // ── State transitions ─────────────────────────────────────────────────────
    public void approve(Outlet outlet) {
        this.status        = STATUS_APPROVED;
        this.createdOutlet = outlet;
        this.reviewedAt    = LocalDateTime.now();
    }

    public void reject(String reason) {
        this.status          = STATUS_REJECTED;
        this.rejectionReason = reason;
        this.reviewedAt      = LocalDateTime.now();
    }
}