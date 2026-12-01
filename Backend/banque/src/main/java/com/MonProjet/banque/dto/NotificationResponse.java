package com.MonProjet.banque.dto;

import java.time.LocalDateTime;

import com.MonProjet.banque.Entity.Notification;

public class NotificationResponse {
    private final Long id;
    private final String titre;
    private final String message;
    private final String type;
    private final boolean lu;
    private final LocalDateTime dateCreation;
    private final Long demandeId;

    public NotificationResponse(
            Long id,
            String titre,
            String message,
            String type,
            boolean lu,
            LocalDateTime dateCreation,
            Long demandeId) {
        this.id = id;
        this.titre = titre;
        this.message = message;
        this.type = type;
        this.lu = lu;
        this.dateCreation = dateCreation;
        this.demandeId = demandeId;
    }

    public static NotificationResponse from(Notification notification) {
        return new NotificationResponse(
                notification.getId(),
                notification.getTitre(),
                notification.getMessage(),
                notification.getType(),
                notification.isLu(),
                notification.getDateCreation(),
                notification.getDemandeId());
    }

    public Long getId() { return id; }
    public String getTitre() { return titre; }
    public String getMessage() { return message; }
    public String getType() { return type; }
    public boolean isLu() { return lu; }
    public LocalDateTime getDateCreation() { return dateCreation; }
    public Long getDemandeId() { return demandeId; }
}
