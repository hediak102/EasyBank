package com.MonProjet.banque.service;

import java.util.List;
import java.util.Objects;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.Notification;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.Repository.NotificationRepository;
import com.MonProjet.banque.dto.NotificationResponse;
import com.MonProjet.banque.exceptions.AccesInterditException;
import com.MonProjet.banque.exceptions.RessourceIntrouvableException;

@Service
public class NotificationService {
    private final ClientRepository clientRepository;
    private final NotificationRepository notificationRepository;

    public NotificationService(
            ClientRepository clientRepository,
            NotificationRepository notificationRepository) {
        this.clientRepository = clientRepository;
        this.notificationRepository = notificationRepository;
    }

    @Transactional
    public Notification creerNotification(
            Client client,
            Long demandeId,
            String type,
            String titre,
            String message) {
        Notification notification = new Notification();
        notification.setClient(client);
        notification.setDemandeId(demandeId);
        notification.setType(type);
        notification.setTitre(titre);
        notification.setMessage(message);
        return notificationRepository.save(notification);
    }

    @Transactional(readOnly = true)
    public List<NotificationResponse> listerMesNotifications(String clientEmail) {
        Client client = trouverClient(clientEmail);
        return notificationRepository.findByClientOrderByDateCreationDesc(client).stream()
                .map(NotificationResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public long compterNonLues(String clientEmail) {
        Client client = trouverClient(clientEmail);
        return notificationRepository.countByClientAndLuFalse(client);
    }

    @Transactional
    public NotificationResponse marquerCommeLue(String clientEmail, Long id) {
        Client client = trouverClient(clientEmail);
        Notification notification = notificationRepository.findById(id)
                .orElseThrow(() -> new RessourceIntrouvableException("Notification introuvable."));

        if (notification.getClient() == null
                || !Objects.equals(notification.getClient().getEmail(), client.getEmail())) {
            throw new AccesInterditException(
                    "Cette notification n'appartient pas au client authentifié.");
        }

        notification.setLu(true);
        return NotificationResponse.from(notificationRepository.save(notification));
    }

    @Transactional
    public void marquerToutesCommeLues(String clientEmail) {
        Client client = trouverClient(clientEmail);
        List<Notification> notifications = notificationRepository.findByClientAndLuFalse(client);
        notifications.forEach(notification -> notification.setLu(true));
        notificationRepository.saveAll(notifications);
    }

    private Client trouverClient(String clientEmail) {
        return clientRepository.findByEmail(clientEmail)
                .orElseThrow(() -> new RessourceIntrouvableException("Client introuvable."));
    }
}
