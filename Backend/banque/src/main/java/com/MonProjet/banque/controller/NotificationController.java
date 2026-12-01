package com.MonProjet.banque.controller;

import java.util.List;
import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.MonProjet.banque.dto.NotificationResponse;
import com.MonProjet.banque.service.NotificationService;

@RestController
@RequestMapping("/api/client/notifications")
public class NotificationController {
    private final NotificationService notificationService;

    public NotificationController(NotificationService notificationService) {
        this.notificationService = notificationService;
    }

    @GetMapping
    public ResponseEntity<List<NotificationResponse>> listerMesNotifications(
            Authentication authentication) {
        return ResponseEntity.ok(
                notificationService.listerMesNotifications(authentication.getName()));
    }

    @GetMapping("/unread-count")
    public ResponseEntity<Map<String, Long>> compterNonLues(Authentication authentication) {
        return ResponseEntity.ok(Map.of(
                "unreadCount",
                notificationService.compterNonLues(authentication.getName())));
    }

    @PutMapping("/{id}/lire")
    public ResponseEntity<NotificationResponse> marquerCommeLue(
            @PathVariable Long id, Authentication authentication) {
        return ResponseEntity.ok(
                notificationService.marquerCommeLue(authentication.getName(), id));
    }

    @PutMapping("/lire-tout")
    public ResponseEntity<Void> marquerToutesCommeLues(Authentication authentication) {
        notificationService.marquerToutesCommeLues(authentication.getName());
        return ResponseEntity.ok().build();
    }
}
