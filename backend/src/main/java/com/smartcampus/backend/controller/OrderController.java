package com.smartcampus.backend.controller;

import com.smartcampus.backend.domain.Order;
import com.smartcampus.backend.dto.OtpRequest;
import com.smartcampus.backend.dto.OrderRequest;
import com.smartcampus.backend.dto.OrderStatusRequest;
import com.smartcampus.backend.exception.ApiException;
import com.smartcampus.backend.repository.OrderRepository;
import com.smartcampus.backend.service.OrderService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Order endpoints.
 *
 * <pre>
 * POST  /api/orders                        STUDENT  — place a new order
 * GET   /api/orders/student/{studentId}    STUDENT  — all orders for a student
 * GET   /api/orders/{id}                   Authenticated — single order detail
 * GET   /api/orders                        MANAGER/ADMIN — all orders (platform-wide)
 * GET   /api/orders/outlet/{outletId}      MANAGER  — all orders for their outlet
 * PATCH /api/orders/{id}/status            MANAGER  — advance status (PLACED→PREPARING→READY)
 * POST  /api/orders/{id}/pickup            MANAGER  — submit OTP to confirm pickup
 * </pre>
 */
@RestController
@RequestMapping("/api/orders")
public class OrderController {

    private final OrderService     orderService;
    private final OrderRepository  orderRepository;

    public OrderController(OrderService    orderService,
                           OrderRepository orderRepository) {
        this.orderService    = orderService;
        this.orderRepository = orderRepository;
    }

    // ── Platform-wide (Admin / SuperAdmin) ───────────────────────────────────

    @GetMapping
    public List<Order> getAllOrders() {
        return orderRepository.findAll();
    }

    // ── Single order ─────────────────────────────────────────────────────────

    @GetMapping("/{id}")
    public Order getOrderById(@PathVariable Long id) {
        return orderRepository.findById(id)
                .orElseThrow(() -> new ApiException("Order not found", 404));
    }

    // ── Student: their own order history ─────────────────────────────────────

    @GetMapping("/student/{studentId}")
    public List<Order> getOrdersByStudent(@PathVariable Long studentId) {
        return orderRepository.findByStudentId(studentId);
    }

    // ── Manager: orders for their outlet (manager dashboard) ─────────────────

    /**
     * Returns all orders for a given outlet, newest first.
     * Used by the manager dashboard to show incoming and past orders.
     *
     * Note: The Flutter layer should further filter by status for the live view
     * (e.g. show PLACED/PREPARING/READY in "active" tab, PICKED/EXPIRED in "history").
     */
    @GetMapping("/outlet/{outletId}")
    public List<Order> getOrdersByOutlet(@PathVariable Long outletId) {
        return orderRepository.findByOutletIdOrderByCreatedAtDesc(outletId);
    }

    // ── Student: place a new order ────────────────────────────────────────────

    @PostMapping
    public Order createOrder(@RequestBody OrderRequest request) {
        return orderService.createOrder(
                request.getStudentId(),
                request.getOutletId(),
                request.getSlotId(),
                request.getPaymentMode(),
                request.getItems()
        );
    }

    // ── Manager: advance order status ────────────────────────────────────────

    /**
     * Advance order status: PLACED → PREPARING → READY.
     * The final step (READY → PICKED) is done exclusively via POST /{id}/pickup with OTP.
     */
    @PatchMapping("/{id}/status")
    public Order updateStatus(@PathVariable Long id,
                              @RequestBody OrderStatusRequest request) {
        return orderService.updateOrderStatus(id, request.getStatus());
    }

    // ── Manager: confirm pickup via OTP ──────────────────────────────────────

    /**
     * Manager confirms student pickup by verifying the 4-digit OTP.
     *
     * <p>For ONLINE orders: order must already be paymentStatus=PAID.
     * <p>For COD orders: cash is assumed collected at this moment — paymentStatus set to PAID.
     *
     * <pre>
     * POST /api/orders/{id}/pickup
     * Role: MANAGER
     * Body: { "otp": "4729" }
     *
     * Success response:
     * {
     *   "message":       "Order picked up successfully.",
     *   "orderId":       5,
     *   "status":        "PICKED",
     *   "paymentStatus": "PAID"
     * }
     *
     * Failure (wrong OTP):
     * 400 { "message": "Incorrect OTP. Please ask the student to show their OTP again." }
     * </pre>
     */
    @PostMapping("/{id}/pickup")
    public Map<String, Object> confirmPickup(
            @PathVariable Long id,
            @Valid @RequestBody OtpRequest request) {

        Order order = orderService.confirmPickup(id, request.getOtp());

        return Map.of(
            "message",       "Order picked up successfully.",
            "orderId",       order.getId(),
            "status",        order.getStatus(),
            "paymentStatus", order.getPaymentStatus()
        );
    }
}