package com.smartcampus.backend.service;

import com.smartcampus.backend.domain.*;
import com.smartcampus.backend.dto.OrderItemRequest;
import com.smartcampus.backend.exception.ApiException;
import com.smartcampus.backend.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Random;

@Service
public class OrderService {

    private final OrderRepository      orderRepository;
    private final UserRepository       userRepository;
    private final OutletRepository     outletRepository;
    private final PickupSlotRepository slotRepository;
    private final MenuItemRepository   menuItemRepository;
    private final OrderItemRepository  orderItemRepository;

    private static final double LOAD_FACTOR   = 0.5;
    private static final int    GRACE_MINUTES = 30;
    private static final Random RANDOM        = new Random();

    public OrderService(OrderRepository      orderRepository,
                        UserRepository       userRepository,
                        OutletRepository     outletRepository,
                        PickupSlotRepository slotRepository,
                        MenuItemRepository   menuItemRepository,
                        OrderItemRepository  orderItemRepository) {

        this.orderRepository     = orderRepository;
        this.userRepository      = userRepository;
        this.outletRepository    = outletRepository;
        this.slotRepository      = slotRepository;
        this.menuItemRepository  = menuItemRepository;
        this.orderItemRepository = orderItemRepository;
    }

    @Transactional
    public Order createOrder(Long studentId,
                             Long outletId,
                             Long slotId,
                             String paymentMode,
                             List<OrderItemRequest> items) {

        if (items == null || items.isEmpty()) {
            throw new ApiException("Order must have at least one item", 400);
        }

        User student = userRepository.findById(studentId)
                .orElseThrow(() -> new ApiException("Student not found", 404));

        // Block students with unpaid penalties
        if ("WARNING".equals(student.getAccountStatus())
                && student.getPendingPenaltyAmount() > 0) {
            throw new ApiException(
                "Your account is suspended due to unpaid penalties of ₹"
                + student.getPendingPenaltyAmount()
                + ". Please clear them before placing a new order.", 403);
        }

        Outlet outlet = outletRepository.findById(outletId)
                .orElseThrow(() -> new ApiException("Outlet not found", 404));

        // Guard: only ACTIVE outlets accept orders.
        // CLOSED = manager closed it temporarily.
        // SUSPENDED = admin-imposed, students should not even see it, but guard anyway.
        if (!Outlet.STATUS_ACTIVE.equals(outlet.getStatus())) {
            String reason = Outlet.STATUS_CLOSED.equals(outlet.getStatus())
                    ? "This outlet is currently closed. Please check back later."
                    : "This outlet is not currently accepting orders.";
            throw new ApiException(reason, 400);
        }

        PickupSlot slot = slotRepository.findById(slotId)
                .orElseThrow(() -> new ApiException("Slot not found", 404));

        if (slot.getCurrentOrders() >= slot.getMaxOrders()) {
            throw new ApiException("Slot is full. Please choose another slot.", 400);
        }

        // Validate items and calculate total
        double totalAmount = 0;
        for (OrderItemRequest itemRequest : items) {
            MenuItem menuItem = menuItemRepository.findById(itemRequest.getMenuItemId())
                    .orElseThrow(() -> new ApiException(
                        "Menu item not found: " + itemRequest.getMenuItemId(), 404));
            if (!menuItem.isAvailable()) {
                throw new ApiException("Menu item is not available: " + menuItem.getName(), 400);
            }
            totalAmount += menuItem.getPrice() * itemRequest.getQuantity();
        }

        // Smart prep time prediction
        int activeCount = orderRepository.findByPickupSlotAndStatusNot(slot, "COMPLETED").size();
        double predictedMinutes = outlet.getAvgPrepTime() + (activeCount * LOAD_FACTOR);
        LocalDateTime readyAt   = LocalDateTime.now().plusMinutes((long) predictedMinutes);
        LocalDateTime expiresAt = readyAt.plusMinutes(GRACE_MINUTES);

        String initialPaymentStatus = "PENDING";

        Order order = new Order(
                student, outlet, slot,
                "PLACED",
                totalAmount,
                paymentMode,
                initialPaymentStatus,
                readyAt,
                expiresAt
        );

        // Generate OTP now for COD orders.
        // For ONLINE orders, OTP is generated in PaymentService.verifyOrderPayment().
        if ("CASH".equals(paymentMode)) {
            order.setPickupOtp(generateOtp());
        }

        orderRepository.save(order);

        // Save order items
        for (OrderItemRequest itemRequest : items) {
            MenuItem menuItem = menuItemRepository.findById(itemRequest.getMenuItemId()).get();
            orderItemRepository.save(new OrderItem(
                    order, menuItem, itemRequest.getQuantity(), menuItem.getPrice()));
        }

        // Increment slot load
        slot.incrementCurrentOrders();
        slotRepository.save(slot);

        return order;
    }

    /**
     * Manager submits the student's 4-digit OTP to confirm pickup.
     *
     * For ONLINE orders: order must already be paymentStatus=PAID before this is called.
     * For CASH orders:   this call simultaneously confirms cash received AND marks pickup.
     *
     * On success: order.status → PICKED, cash orders also → paymentStatus = PAID.
     */
    @Transactional
    public Order confirmPickup(Long orderId, String submittedOtp) {

        Order order = orderRepository.findById(orderId)
                .orElseThrow(() -> new ApiException("Order not found", 404));

        // Must be in READY state to be picked up
        if (!"READY".equals(order.getStatus())) {
            throw new ApiException(
                "Order cannot be picked up in its current state: " + order.getStatus()
                + ". Order must be READY first.", 400);
        }

        // ONLINE orders must be paid before pickup
        if ("ONLINE".equals(order.getPaymentMode())
                && !"PAID".equals(order.getPaymentStatus())) {
            throw new ApiException(
                "Online payment has not been completed for this order.", 400);
        }

        // OTP must be set
        if (order.getPickupOtp() == null) {
            throw new ApiException("No OTP found for this order.", 500);
        }

        // Verify OTP
        if (!order.getPickupOtp().equals(submittedOtp)) {
            throw new ApiException("Incorrect OTP. Please ask the student to show their OTP again.", 400);
        }

        // Mark picked up
        order.setStatus("PICKED");

        // For COD: cash is handed over at this moment, so mark as PAID
        if ("CASH".equals(order.getPaymentMode())) {
            order.setPaymentStatus("PAID");
        }

        return orderRepository.save(order);
    }

    @Transactional
    public Order updateOrderStatus(Long orderId, String newStatus) {

        Order order = orderRepository.findById(orderId)
                .orElseThrow(() -> new ApiException("Order not found", 404));

        String currentStatus = order.getStatus();
        if (!isValidTransition(currentStatus, newStatus)) {
            throw new ApiException(
                "Invalid status transition: " + currentStatus + " → " + newStatus, 400);
        }

        order.setStatus(newStatus);
        return orderRepository.save(order);
    }

    // ── Helpers ───────────────────────────────────────────────────────────────

    /** Generates a zero-padded 4-digit OTP string, e.g. "0472", "9831". */
    public static String generateOtp() {
        return String.format("%04d", RANDOM.nextInt(10000));
    }

    private boolean isValidTransition(String current, String next) {
        return switch (current) {
            case "PLACED"    -> next.equals("PREPARING");
            case "PREPARING" -> next.equals("READY");
            // PICKED is handled exclusively via confirmPickup() — not this method
            default          -> false;
        };
    }
}