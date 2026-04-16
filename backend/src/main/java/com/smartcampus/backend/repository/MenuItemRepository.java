package com.smartcampus.backend.repository;

import com.smartcampus.backend.domain.MenuItem;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MenuItemRepository extends JpaRepository<MenuItem, Long> {

    /** All items for an outlet (manager view — includes out-of-stock). */
    List<MenuItem> findByOutletId(Long outletId);

    /** Available items only — shown to students on the ordering screen. */
    List<MenuItem> findByOutletIdAndIsAvailableTrue(Long outletId);
}