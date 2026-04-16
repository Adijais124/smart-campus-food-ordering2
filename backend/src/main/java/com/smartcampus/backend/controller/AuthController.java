package com.smartcampus.backend.controller;

import com.smartcampus.backend.domain.Campus;
import com.smartcampus.backend.domain.Role;
import com.smartcampus.backend.domain.User;
import com.smartcampus.backend.dto.AuthRequest;
import com.smartcampus.backend.dto.RegisterRequest;
import com.smartcampus.backend.exception.ApiException;
import com.smartcampus.backend.repository.CampusRepository;
import com.smartcampus.backend.repository.RoleRepository;
import com.smartcampus.backend.repository.UserRepository;
import com.smartcampus.backend.security.JwtUtil;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final UserRepository   userRepo;
    private final RoleRepository   roleRepo;
    private final CampusRepository campusRepo;
    private final JwtUtil          jwtUtil;
    private final PasswordEncoder  passwordEncoder;

    public AuthController(UserRepository userRepo,
                           RoleRepository roleRepo,
                           CampusRepository campusRepo,
                           JwtUtil jwtUtil,
                           PasswordEncoder passwordEncoder) {
        this.userRepo        = userRepo;
        this.roleRepo        = roleRepo;
        this.campusRepo      = campusRepo;
        this.jwtUtil         = jwtUtil;
        this.passwordEncoder = passwordEncoder;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /api/auth/login
    // ─────────────────────────────────────────────────────────────────────────

    @PostMapping("/login")
    public Map<String, String> login(@RequestBody AuthRequest request) {

        User user = userRepo.findByEmail(request.getEmail())
                .orElseThrow(() -> new ApiException("Invalid email or password", 401));

        if (!passwordEncoder.matches(request.getPassword(), user.getPasswordHash())) {
            throw new ApiException("Invalid email or password", 401);
        }

        if (!"ACTIVE".equals(user.getAccountStatus())) {
            throw new ApiException("Your account is " + user.getAccountStatus()
                    + ". Please contact support.", 403);
        }

        String token = jwtUtil.generateToken(user.getEmail(), user.getRole().getName());

        // HashMap used instead of Map.of() because Map.of() does not allow null values,
        // and campusId is null for SUPERADMIN.
        Map<String, String> response = new HashMap<>();
        response.put("token",          token);
        response.put("role",           user.getRole().getName());
        response.put("name",           user.getFullName());
        response.put("email",          user.getEmail());
        response.put("id",             String.valueOf(user.getId()));
        response.put("accountStatus",  user.getAccountStatus());
        response.put("pendingPenalty", String.valueOf(user.getPendingPenaltyAmount()));
        response.put("noShowCount",    String.valueOf(user.getNoShowCount()));

        // campusId is present for ADMIN, MANAGER, STUDENT — not for SUPERADMIN
        if (user.getCampus() != null) {
            response.put("campusId",   String.valueOf(user.getCampus().getId()));
            response.put("campusName", user.getCampus().getName());
        }

        return response;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /api/auth/register  — student self-registration
    //
    // Rules:
    //  1. Role is always STUDENT — cannot self-register as ADMIN or MANAGER.
    //  2. Campus is inferred from email domain. If no matching campus exists,
    //     the student is rejected with a clear error message.
    //  3. Campus must be ACTIVE — deactivated campuses block new registrations.
    //  4. Email must be unique.
    // ─────────────────────────────────────────────────────────────────────────

    @PostMapping("/register")
    @ResponseStatus(HttpStatus.CREATED)
    public Map<String, String> register(@Valid @RequestBody RegisterRequest request) {

        String email = request.getEmail().toLowerCase().trim();

        // 1. Duplicate check
        if (userRepo.findByEmail(email).isPresent()) {
            throw new ApiException("An account with this email already exists.", 409);
        }

        // 2. Campus lookup by email domain
        String domain = email.substring(email.indexOf('@') + 1);
        Campus campus = campusRepo.findByEmailDomain(domain)
                .orElseThrow(() -> new ApiException(
                        "No registered campus found for email domain '@" + domain + "'. "
                        + "Your campus may not be on the platform yet.", 404));

        // 3. Campus must be active (deactivated via POST /api/campuses/{id}/deactivate)
        if (!"ACTIVE".equals(campus.getStatus())) {
            throw new ApiException("The campus for your email domain is not currently active.", 403);
        }

        // 4. Assign STUDENT role
        Role studentRole = roleRepo.findByName("STUDENT")
                .orElseThrow(() -> new ApiException("STUDENT role not seeded — contact support.", 500));

        // 5. Create user
        User student = new User(
                request.getFullName(),
                email,
                passwordEncoder.encode(request.getPassword()),
                studentRole,
                campus
        );
        userRepo.save(student);

        // 6. Return a token so the user is logged in immediately after registration
        String token = jwtUtil.generateToken(student.getEmail(), "STUDENT");

        Map<String, String> response = new HashMap<>();
        response.put("token",          token);
        response.put("role",           "STUDENT");
        response.put("name",           student.getFullName());
        response.put("email",          student.getEmail());
        response.put("id",             String.valueOf(student.getId()));
        response.put("campusId",       String.valueOf(campus.getId()));
        response.put("campusName",     campus.getName());
        response.put("accountStatus",  student.getAccountStatus());
        response.put("pendingPenalty", String.valueOf(student.getPendingPenaltyAmount()));
        response.put("noShowCount",    String.valueOf(student.getNoShowCount()));

        return response;
    }
}