package com.MonProjet.banque.controller;

import java.util.List;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.MonProjet.banque.dto.CompteResponse;
import com.MonProjet.banque.dto.DepotRequest;
import com.MonProjet.banque.dto.DepotResponse;
import com.MonProjet.banque.dto.RetraitRequest;
import com.MonProjet.banque.dto.RetraitResponse;
import com.MonProjet.banque.dto.TransfertRequest;
import com.MonProjet.banque.dto.TransfertResponse;
import com.MonProjet.banque.service.DepotService;

@RestController
@RequestMapping("/api/client/comptes")
public class ClientCompteController {
    private final DepotService depotService;

    public ClientCompteController(DepotService depotService) {
        this.depotService = depotService;
    }

    @GetMapping
    public List<CompteResponse> listerComptes(Authentication authentication) {
        return depotService.listerComptes(authentication.getName());
    }

    @GetMapping("/{nCompteDestination}/verification")
    public ResponseEntity<Void> verifierCompteDestination(
            @PathVariable String nCompteDestination) {
        depotService.verifierCompteDestination(nCompteDestination);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/{nCompte}/depot")
    public ResponseEntity<DepotResponse> deposer(
            @PathVariable String nCompte,
            @Valid @RequestBody DepotRequest request,
            Authentication authentication) {
        DepotResponse response =
                depotService.deposer(authentication.getName(), nCompte, request.getMontant());
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @PostMapping("/{nCompte}/retrait")
    public ResponseEntity<RetraitResponse> retirer(
            @PathVariable String nCompte,
            @Valid @RequestBody RetraitRequest request,
            Authentication authentication) {
        RetraitResponse response =
                depotService.retirer(authentication.getName(), nCompte, request.getMontant());
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @PostMapping("/{nCompteSource}/transfert")
    public ResponseEntity<TransfertResponse> transferer(
            @PathVariable String nCompteSource,
            @Valid @RequestBody TransfertRequest request,
            Authentication authentication) {
        TransfertResponse response = depotService.transferer(
                authentication.getName(), nCompteSource, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }
}
