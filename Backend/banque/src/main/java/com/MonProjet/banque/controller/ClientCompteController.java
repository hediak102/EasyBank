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

    @PostMapping("/{nCompte}/depot")
    public ResponseEntity<DepotResponse> deposer(
            @PathVariable String nCompte,
            @Valid @RequestBody DepotRequest request,
            Authentication authentication) {
        DepotResponse response =
                depotService.deposer(authentication.getName(), nCompte, request.getMontant());
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }
}
