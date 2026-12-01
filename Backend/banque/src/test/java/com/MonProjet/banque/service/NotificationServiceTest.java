package com.MonProjet.banque.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.Notification;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.Repository.NotificationRepository;
import com.MonProjet.banque.exceptions.AccesInterditException;
import com.MonProjet.banque.exceptions.RessourceIntrouvableException;

@ExtendWith(MockitoExtension.class)
class NotificationServiceTest {
    @Mock
    private ClientRepository clientRepository;

    @Mock
    private NotificationRepository notificationRepository;

    private NotificationService service;
    private Client client;

    @BeforeEach
    void setUp() {
        service = new NotificationService(clientRepository, notificationRepository);
        client = client("client@example.com");
        when(clientRepository.findByEmail(client.getEmail()))
                .thenReturn(Optional.of(client));
    }

    @Test
    void listsNotificationsForResolvedClientOnly() {
        Notification notification = notification(client, "DEMANDE_VALIDEE");
        when(notificationRepository.findByClientOrderByDateCreationDesc(client))
                .thenReturn(List.of(notification));

        var responses = service.listerMesNotifications(client.getEmail());

        assertEquals(1, responses.size());
        assertEquals("DEMANDE_VALIDEE", responses.get(0).getType());
        assertEquals(notification.getTitre(), responses.get(0).getTitre());
        verify(notificationRepository).findByClientOrderByDateCreationDesc(client);
    }

    @Test
    void countsUnreadNotificationsForResolvedClient() {
        when(notificationRepository.countByClientAndLuFalse(client)).thenReturn(3L);

        assertEquals(3L, service.compterNonLues(client.getEmail()));

        verify(notificationRepository).countByClientAndLuFalse(client);
    }

    @Test
    void marksOwnedNotificationAsRead() {
        Notification notification = notification(client, "DEMANDE_VALIDEE");
        when(notificationRepository.findById(7L)).thenReturn(Optional.of(notification));
        when(notificationRepository.save(any(Notification.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        var response = service.marquerCommeLue(client.getEmail(), 7L);

        assertTrue(notification.isLu());
        assertTrue(response.isLu());
        verify(notificationRepository).save(notification);
    }

    @Test
    void refusesToMarkAnotherClientsNotificationAsRead() {
        Client autreClient = client("autre@example.com");
        Notification notification = notification(autreClient, "DEMANDE_REFUSEE");
        when(notificationRepository.findById(8L)).thenReturn(Optional.of(notification));

        assertThrows(
                AccesInterditException.class,
                () -> service.marquerCommeLue(client.getEmail(), 8L));

        assertFalse(notification.isLu());
        verify(notificationRepository, never()).save(any(Notification.class));
    }

    @Test
    void returnsNotFoundForUnknownNotification() {
        when(notificationRepository.findById(99L)).thenReturn(Optional.empty());

        assertThrows(
                RessourceIntrouvableException.class,
                () -> service.marquerCommeLue(client.getEmail(), 99L));
    }

    @Test
    void marksAllUnreadNotificationsForResolvedClientAsRead() {
        Notification first = notification(client, "DEMANDE_VALIDEE");
        Notification second = notification(client, "DEMANDE_REFUSEE");
        List<Notification> unread = List.of(first, second);
        when(notificationRepository.findByClientAndLuFalse(client)).thenReturn(unread);

        service.marquerToutesCommeLues(client.getEmail());

        assertTrue(first.isLu());
        assertTrue(second.isLu());
        verify(notificationRepository).saveAll(unread);
    }

    private Client client(String email) {
        Client value = new Client();
        value.setEmail(email);
        return value;
    }

    private Notification notification(Client owner, String type) {
        Notification value = new Notification();
        value.setClient(owner);
        value.setType(type);
        value.setTitre("Décision de votre demande");
        value.setMessage("Votre demande a été traitée.");
        value.setDemandeId(42L);
        return value;
    }
}
