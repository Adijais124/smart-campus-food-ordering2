package com.smartcampus.backend.controller;

import java.util.List;
import com.smartcampus.backend.domain.*;
import com.smartcampus.backend.dto.UserRequest;
import com.smartcampus.backend.repository.*;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final UserRepository userRepository;
    private final RoleRepository roleRepository;
    private final CampusRepository campusRepository;
    private final PasswordEncoder passwordEncoder;

    public UserController(UserRepository userRepository,
                          RoleRepository roleRepository,
                          CampusRepository campusRepository,
                          PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.roleRepository = roleRepository;
        this.campusRepository = campusRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @GetMapping
    public List<User> getAllUsers() {
        return userRepository.findAll();
    }

    @PostMapping
    public User createUser(@RequestBody UserRequest request) {

        Role role = roleRepository.findById(request.getRoleId())
                .orElseThrow(() -> new RuntimeException("Role not found"));

        Campus campus = campusRepository.findById(request.getCampusId())
                .orElseThrow(() -> new RuntimeException("Campus not found"));

        if (!request.getEmail().endsWith("@" + campus.getEmailDomain())) {
            throw new RuntimeException("Email does not match campus domain");
        }

        User user = new User(
                request.getFullName(),
                request.getEmail(),
                passwordEncoder.encode(request.getPassword()),  // ← hashed
                role,
                campus
        );

        return userRepository.save(user);
    }
}