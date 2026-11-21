package com.MonProjet.banque.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.lenient;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.math.BigDecimal;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.MonProjet.banque.Entity.Client;
import com.MonProjet.banque.Entity.CodeRetrait;
import com.MonProjet.banque.Entity.Compte;
import com.MonProjet.banque.Entity.StatutTransaction;
import com.MonProjet.banque.Entity.Transaction;
import com.MonProjet.banque.Entity.TypeCompte;
import com.MonProjet.banque.Entity.TypeTransaction;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.Repository.CodeRetraitRepository;
import com.MonProjet.banque.Repository.CompteRepository;
import com.MonProjet.banque.Repository.TransactionRepository;
import com.MonProjet.banque.dto.TransfertRequest;
import com.MonProjet.banque.exceptions.AccesInterditException;
import com.MonProjet.banque.exceptions.RessourceIntrouvableException;

@ExtendWith(MockitoExtension.class)
class DepotServiceTest {
    private static final String EMAIL = "client@example.com";
    private static final String NUMERO_COMPTE = "123456789012";

    @Mock
    private ClientRepository clientRepository;
    @Mock
    private CompteRepository compteRepository;
    @Mock
    private TransactionRepository transactionRepository;
    @Mock
    private CodeRetraitRepository codeRetraitRepository;

    private DepotService service;
    private Client client;
    private Compte compte;

    @BeforeEach
    void setUp() {
        service = new DepotService(
                clientRepository, compteRepository, transactionRepository, codeRetraitRepository);
        client = new Client();
        client.setEmail(EMAIL);
        client.setCin("AB123456");

        compte = new Compte();
        compte.setNCompte(NUMERO_COMPTE);
        compte.setSolde(new BigDecimal("25.00"));
        compte.setTypeCompte(TypeCompte.COURANT);
        compte.setClient(client);

        lenient().when(clientRepository.findByEmail(EMAIL)).thenReturn(Optional.of(client));
        lenient().when(compteRepository.findByNCompte(NUMERO_COMPTE))
                .thenReturn(Optional.of(compte));
        lenient().when(compteRepository.findByNCompteForUpdate(NUMERO_COMPTE))
                .thenReturn(Optional.of(compte));
        lenient().when(compteRepository.save(any(Compte.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
        lenient().when(transactionRepository.save(any(Transaction.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
        lenient().when(codeRetraitRepository.save(any(CodeRetrait.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
    }

    @Test
    void validDepositIncreasesBalanceAndCreatesTransaction() {
        var response = service.deposer(EMAIL, NUMERO_COMPTE, new BigDecimal("10.50"));

        assertEquals(new BigDecimal("35.50"), compte.getSolde());
        assertEquals(new BigDecimal("35.50"), response.getNouveauSolde());
        assertEquals(TypeTransaction.DEPOT, response.getType());
        assertEquals(StatutTransaction.VALIDEE, response.getStatut());
        assertNotNull(response.getReference());
        assertNotNull(response.getDate());

        var captor = ArgumentCaptor.forClass(Transaction.class);
        verify(transactionRepository).save(captor.capture());
        Transaction transaction = captor.getValue();
        assertEquals(new BigDecimal("10.50"), transaction.getMontant());
        assertEquals(TypeTransaction.DEPOT, transaction.getType());
        assertEquals(StatutTransaction.VALIDEE, transaction.getStatut());
        assertSame(compte, transaction.getCompteDestination());
        org.junit.jupiter.api.Assertions.assertNull(transaction.getCompteSource());
    }

    @Test
    void rejectsZeroAndNegativeAmounts() {
        assertThrows(IllegalArgumentException.class,
                () -> service.deposer(EMAIL, NUMERO_COMPTE, BigDecimal.ZERO));
        assertThrows(IllegalArgumentException.class,
                () -> service.deposer(EMAIL, NUMERO_COMPTE, new BigDecimal("-1.00")));

        verify(compteRepository, never()).save(any(Compte.class));
        verify(transactionRepository, never()).save(any(Transaction.class));
    }

    @Test
    void rejectsAmountsOverLimitOrWithMoreThanTwoDecimals() {
        assertThrows(IllegalArgumentException.class,
                () -> service.deposer(EMAIL, NUMERO_COMPTE, new BigDecimal("10000.01")));
        assertThrows(IllegalArgumentException.class,
                () -> service.deposer(EMAIL, NUMERO_COMPTE, new BigDecimal("1.001")));

        verify(compteRepository, never()).save(any(Compte.class));
        verify(transactionRepository, never()).save(any(Transaction.class));
    }

    @Test
    void rejectsAccountOwnedByAnotherClient() {
        Client otherClient = new Client();
        otherClient.setCin("ZZ987654");
        compte.setClient(otherClient);

        assertThrows(AccesInterditException.class,
                () -> service.deposer(EMAIL, NUMERO_COMPTE, new BigDecimal("10.00")));

        verify(compteRepository, never()).save(any(Compte.class));
        verify(transactionRepository, never()).save(any(Transaction.class));
    }

    @Test
    void rejectsUnknownAccount() {
        when(compteRepository.findByNCompteForUpdate(NUMERO_COMPTE))
                .thenReturn(Optional.empty());

        assertThrows(RessourceIntrouvableException.class,
                () -> service.deposer(EMAIL, NUMERO_COMPTE, new BigDecimal("10.00")));

        verify(compteRepository, never()).save(any(Compte.class));
        verify(transactionRepository, never()).save(any(Transaction.class));
    }

    @Test
    void verifiesDestinationAccountExistence() {
        service.verifierCompteDestination(NUMERO_COMPTE);

        when(compteRepository.findByNCompte("999999999999")).thenReturn(Optional.empty());

        assertThrows(RessourceIntrouvableException.class,
                () -> service.verifierCompteDestination("999999999999"));
    }

    @Test
    void validTransferMovesMoneyAndCreatesTransaction() {
        Compte destination = new Compte();
        destination.setNCompte("210987654321");
        destination.setSolde(new BigDecimal("5.00"));
        destination.setTypeCompte(TypeCompte.EPARGNE);
        destination.setClient(new Client());
        when(compteRepository.findByNCompte(destination.getNCompte()))
                .thenReturn(Optional.of(destination));
        when(compteRepository.findByNCompteForUpdate(destination.getNCompte()))
                .thenReturn(Optional.of(destination));

        var request = new TransfertRequest();
        request.setNCompteDestination(destination.getNCompte());
        request.setMontant(new BigDecimal("10.50"));
        request.setMotif("Aide familiale");

        var response = service.transferer(EMAIL, NUMERO_COMPTE, request);

        assertEquals(new BigDecimal("14.50"), compte.getSolde());
        assertEquals(new BigDecimal("15.50"), destination.getSolde());
        assertEquals(new BigDecimal("14.50"), response.getNouveauSolde());
        assertEquals(TypeTransaction.TRANSFERT, response.getType());
        assertEquals("Aide familiale", response.getMotif());
        assertEquals(destination.getNCompte(), response.getCompteDestination());
        verify(compteRepository, times(2)).save(any(Compte.class));

        var captor = ArgumentCaptor.forClass(Transaction.class);
        verify(transactionRepository).save(captor.capture());
        assertSame(compte, captor.getValue().getCompteSource());
        assertSame(destination, captor.getValue().getCompteDestination());
    }

    @Test
    void rejectsTransferWhenBalanceIsInsufficient() {
        Compte destination = new Compte();
        destination.setNCompte("210987654321");
        destination.setSolde(BigDecimal.ZERO);
        when(compteRepository.findByNCompte(destination.getNCompte()))
                .thenReturn(Optional.of(destination));
        when(compteRepository.findByNCompteForUpdate(destination.getNCompte()))
                .thenReturn(Optional.of(destination));

        var request = new TransfertRequest();
        request.setNCompteDestination(destination.getNCompte());
        request.setMontant(new BigDecimal("25.01"));
        request.setMotif("Paiement");

        assertThrows(IllegalArgumentException.class,
                () -> service.transferer(EMAIL, NUMERO_COMPTE, request));
        verify(compteRepository, never()).save(any(Compte.class));
        verify(transactionRepository, never()).save(any(Transaction.class));
    }

    @Test
    void validWithdrawalDecreasesBalanceAndCreatesTransaction() {
        var response = service.retirer(EMAIL, NUMERO_COMPTE, new BigDecimal("10.50"));

        assertEquals(new BigDecimal("14.50"), compte.getSolde());
        assertEquals(new BigDecimal("14.50"), response.getNouveauSolde());
        assertEquals(TypeTransaction.RETRAIT, response.getType());
        assertEquals(StatutTransaction.EN_ATTENTE, response.getStatut());
        assertNotNull(response.getReference());
        assertNotNull(response.getExpirationCode());
        org.junit.jupiter.api.Assertions.assertTrue(
                response.getCodeRetrait().matches("\\d{8}"));

        var captor = ArgumentCaptor.forClass(Transaction.class);
        verify(transactionRepository).save(captor.capture());
        assertEquals(new BigDecimal("10.50"), captor.getValue().getMontant());
        assertEquals(TypeTransaction.RETRAIT, captor.getValue().getType());
        assertEquals(StatutTransaction.EN_ATTENTE, captor.getValue().getStatut());
        assertSame(compte, captor.getValue().getCompteSource());
        org.junit.jupiter.api.Assertions.assertNull(captor.getValue().getCompteDestination());

        var codeCaptor = ArgumentCaptor.forClass(CodeRetrait.class);
        verify(codeRetraitRepository).save(codeCaptor.capture());
        assertNotNull(codeCaptor.getValue().getCodeHash());
        org.junit.jupiter.api.Assertions.assertNotEquals(
                response.getCodeRetrait(), codeCaptor.getValue().getCodeHash());
        assertSame(captor.getValue(), codeCaptor.getValue().getTransaction());
    }

    @Test
    void withdrawalCodeCanBeRedeemedOnlyOnce() {
        var withdrawal = service.retirer(EMAIL, NUMERO_COMPTE, new BigDecimal("10.50"));
        var codeCaptor = ArgumentCaptor.forClass(CodeRetrait.class);
        verify(codeRetraitRepository).save(codeCaptor.capture());
        CodeRetrait code = codeCaptor.getValue();
        when(codeRetraitRepository.findByCodeHashForUpdate(code.getCodeHash()))
                .thenReturn(Optional.of(code));

        var result = service.validerCodeRetrait(withdrawal.getCodeRetrait());

        assertEquals(true, result.isAutorise());
        assertEquals(StatutTransaction.VALIDEE, code.getTransaction().getStatut());
        assertNotNull(code.getDateUtilisation());
        assertEquals(new BigDecimal("14.50"), compte.getSolde());

        var secondAttempt = service.validerCodeRetrait(withdrawal.getCodeRetrait());
        assertEquals(false, secondAttempt.isAutorise());
        assertEquals(new BigDecimal("14.50"), compte.getSolde());
    }

    @Test
    void expiredWithdrawalCodeRefundsReservedAmount() {
        var withdrawal = service.retirer(EMAIL, NUMERO_COMPTE, new BigDecimal("10.50"));
        var codeCaptor = ArgumentCaptor.forClass(CodeRetrait.class);
        verify(codeRetraitRepository).save(codeCaptor.capture());
        CodeRetrait code = codeCaptor.getValue();
        code.setDateExpiration(java.time.LocalDateTime.now().minusMinutes(1));
        when(codeRetraitRepository.findExpiredPendingCodes(
                any(java.time.LocalDateTime.class), any(StatutTransaction.class)))
                .thenReturn(java.util.List.of(code));
        when(codeRetraitRepository.findByCodeHashForUpdate(code.getCodeHash()))
                .thenReturn(Optional.of(code));

        var result = service.validerCodeRetrait(withdrawal.getCodeRetrait());

        assertEquals(false, result.isAutorise());
        assertEquals(StatutTransaction.REJETEE, code.getTransaction().getStatut());
        assertEquals(new BigDecimal("25.00"), compte.getSolde());
    }

    @Test
    void rejectsWithdrawalWhenBalanceIsInsufficient() {
        assertThrows(IllegalArgumentException.class,
                () -> service.retirer(EMAIL, NUMERO_COMPTE, new BigDecimal("25.01")));

        verify(compteRepository, never()).save(any(Compte.class));
        verify(transactionRepository, never()).save(any(Transaction.class));
    }

    @Test
    void rejectsWithdrawalFromAnotherClientsAccount() {
        Client otherClient = new Client();
        otherClient.setCin("ZZ987654");
        compte.setClient(otherClient);

        assertThrows(AccesInterditException.class,
                () -> service.retirer(EMAIL, NUMERO_COMPTE, new BigDecimal("10.00")));

        verify(compteRepository, never()).save(any(Compte.class));
        verify(transactionRepository, never()).save(any(Transaction.class));
    }

    @Test
    void rejectsTransferToAnotherAccountOfSameClient() {
        Compte ownDestination = new Compte();
        ownDestination.setNCompte("210987654321");
        ownDestination.setSolde(BigDecimal.ZERO);
        ownDestination.setClient(client);
        when(compteRepository.findByNCompte(ownDestination.getNCompte()))
                .thenReturn(Optional.of(ownDestination));

        var request = new TransfertRequest();
        request.setNCompteDestination(ownDestination.getNCompte());
        request.setMontant(new BigDecimal("10.00"));
        request.setMotif("Test");

        assertThrows(IllegalArgumentException.class,
                () -> service.transferer(EMAIL, NUMERO_COMPTE, request));
        verify(compteRepository, never()).save(any(Compte.class));
        verify(transactionRepository, never()).save(any(Transaction.class));
    }
}
