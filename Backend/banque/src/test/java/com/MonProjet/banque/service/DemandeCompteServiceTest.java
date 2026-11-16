package com.MonProjet.banque.service;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.mockito.Mockito.lenient;

import java.nio.file.Files;
import java.nio.file.Path;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.ArgumentCaptor;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.Compte;
import com.MonProjet.banque.Entity.DemandeCompte;
import com.MonProjet.banque.Entity.StatutDemande;
import com.MonProjet.banque.Entity.TypeCompte;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.Repository.CompteRepository;
import com.MonProjet.banque.Repository.DemandeCompteRepository;

@ExtendWith(MockitoExtension.class)
class DemandeCompteServiceTest {
    @Mock
    private ClientRepository clientRepository;

    @Mock
    private DemandeCompteRepository demandeRepository;

    @Mock
    private CompteRepository compteRepository;

    private Path storage;
    private DemandeCompteService service;
    private Client client;
    private Authentication authentication;

    @BeforeEach
    void setUp() throws Exception {
        storage = Files.createTempDirectory("easybank-cin-test");
        service = new DemandeCompteService(
                clientRepository, demandeRepository, compteRepository, storage.toString());
        client = new Client();
        client.setCin("AB123456");
        client.setEmail("client@example.com");
        authentication = new UsernamePasswordAuthenticationToken(
                "client@example.com", "password",
                java.util.List.of(() -> "ROLE_CLIENT"));
        lenient().when(clientRepository.findByEmail("client@example.com"))
                .thenReturn(java.util.Optional.of(client));
        lenient().when(demandeRepository.save(any(DemandeCompte.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
    }

    @AfterEach
    void tearDown() throws Exception {
        try (var files = Files.walk(storage)) {
            files.sorted(java.util.Comparator.reverseOrder()).forEach(path -> {
                try {
                    Files.deleteIfExists(path);
                } catch (Exception ignored) {
                }
            });
        }
    }

    @Test
    void acceptsValidRequest() {
        var file = new MockMultipartFile("cinDocument", "cin.jpg", "image/jpeg",
                new byte[] {(byte) 0xff, (byte) 0xd8, (byte) 0xff});

        service.create(TypeCompte.COURANT, file, authentication);

        var captor = ArgumentCaptor.forClass(DemandeCompte.class);
        verify(demandeRepository).save(captor.capture());
        var savedRequest = captor.getValue();
        org.junit.jupiter.api.Assertions.assertSame(client, savedRequest.getClient());
        org.junit.jupiter.api.Assertions.assertEquals(TypeCompte.COURANT, savedRequest.getTypeCompte());
        org.junit.jupiter.api.Assertions.assertEquals(StatutDemande.EN_ATTENTE, savedRequest.getStatut());
        org.junit.jupiter.api.Assertions.assertNotNull(savedRequest.getCinDocument());
        org.junit.jupiter.api.Assertions.assertNotNull(savedRequest.getDateCreation());
    }

    @Test
    void rejectsMissingType() {
        var file = new MockMultipartFile("cinDocument", "cin.jpg", "image/jpeg",
                new byte[] {(byte) 0xff, (byte) 0xd8, (byte) 0xff});

        assertThrows(IllegalArgumentException.class,
                () -> service.create(null, file, authentication));
    }

    @Test
    void rejectsMissingFile() {
        assertThrows(IllegalArgumentException.class,
                () -> service.create(TypeCompte.COURANT, null, authentication));
    }

    @Test
    void rejectsInvalidFileType() {
        var file = new MockMultipartFile("cinDocument", "cin.pdf", "application/pdf", new byte[] {1});

        assertThrows(IllegalArgumentException.class,
                () -> service.create(TypeCompte.COURANT, file, authentication));
    }

    @Test
    void rejectsOversizedFile() {
        var file = new MockMultipartFile(
                "cinDocument", "cin.jpg", "image/jpeg", new byte[5 * 1024 * 1024 + 1]);

        assertThrows(IllegalArgumentException.class,
                () -> service.create(TypeCompte.COURANT, file, authentication));
    }

    @Test
    void rejectsDuplicatePendingRequest() {
        var file = new MockMultipartFile("cinDocument", "cin.jpg", "image/jpeg",
                new byte[] {(byte) 0xff, (byte) 0xd8, (byte) 0xff});
        when(demandeRepository.existsByClientCinAndTypeCompteAndStatut(
                "AB123456", TypeCompte.COURANT, StatutDemande.EN_ATTENTE)).thenReturn(true);

        assertThrows(RuntimeException.class,
                () -> service.create(TypeCompte.COURANT, file, authentication));
        verify(demandeRepository, never()).save(any(DemandeCompte.class));
    }

    @Test
    void rejectsUnauthenticatedRequest() {
        var file = new MockMultipartFile("cinDocument", "cin.jpg", "image/jpeg", new byte[] {1});

        assertThrows(RuntimeException.class,
                () -> service.create(TypeCompte.COURANT, file, null));
    }

    @Test
    void approvingPendingRequestOpensAccountAndUpdatesStatus() {
        var demande = new DemandeCompte();
        demande.setClient(client);
        demande.setTypeCompte(TypeCompte.EPARGNE);
        when(demandeRepository.findById(42L)).thenReturn(java.util.Optional.of(demande));

        service.approuver(42L);

        var captor = ArgumentCaptor.forClass(Compte.class);
        verify(compteRepository).save(captor.capture());
        org.junit.jupiter.api.Assertions.assertSame(client, captor.getValue().getClient());
        org.junit.jupiter.api.Assertions.assertEquals(TypeCompte.EPARGNE, captor.getValue().getTypeCompte());
        org.junit.jupiter.api.Assertions.assertEquals(StatutDemande.VALIDEE, demande.getStatut());
    }

    @Test
    void cannotApproveAnAlreadyReviewedRequest() {
        var demande = new DemandeCompte();
        demande.setStatut(StatutDemande.REFUSEE);
        when(demandeRepository.findById(42L)).thenReturn(java.util.Optional.of(demande));

        assertThrows(IllegalArgumentException.class, () -> service.approuver(42L));
        verify(compteRepository, never()).save(any(Compte.class));
    }
}
