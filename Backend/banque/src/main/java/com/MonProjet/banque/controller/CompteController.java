package com.MonProjet.banque.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.security.core.Authentication;

import com.MonProjet.banque.Entity.TypeCompte;
import com.MonProjet.banque.dto.DemandeCompteResponse;
import com.MonProjet.banque.service.DemandeCompteService;

@RestController
@RequestMapping("/api/comptes")
public class CompteController {
    private final DemandeCompteService demandeService;

    public CompteController(DemandeCompteService demandeService) {
        this.demandeService = demandeService;
    }

    @GetMapping("/demandes")
    public ResponseEntity<List<DemandeCompteResponse>> listerMesDemandes(
            Authentication authentication) {
        return ResponseEntity.ok(demandeService.listerMesDemandes(authentication.getName()));
    }

    @PostMapping(value = "/demandes", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<DemandeCompteResponse> requestAccount(
            @RequestPart(value = "typeCompte", required = false) String rawType,
            @RequestPart(value = "cinDocument", required = false) MultipartFile cinDocument,
            Authentication authentication) {
        TypeCompte typeCompte;
        try {
            typeCompte = rawType == null ? null : TypeCompte.valueOf(rawType.toUpperCase());
        } catch (IllegalArgumentException ex) {
            throw new IllegalArgumentException("Le type de compte doit être COURANT ou EPARGNE.");
        }
        DemandeCompteResponse response =
                demandeService.create(typeCompte, cinDocument, authentication);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }
}
