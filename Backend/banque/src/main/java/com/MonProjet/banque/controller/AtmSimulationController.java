package com.MonProjet.banque.controller;

import jakarta.validation.Valid;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.MonProjet.banque.dto.ValidationRetraitRequest;
import com.MonProjet.banque.dto.ValidationRetraitResponse;
import com.MonProjet.banque.service.DepotService;

@RestController
@RequestMapping("/api/atm/retraits")
public class AtmSimulationController {
    private final DepotService depotService;

    public AtmSimulationController(DepotService depotService) {
        this.depotService = depotService;
    }

    @PostMapping("/validation")
    public ResponseEntity<ValidationRetraitResponse> validerCode(
            @Valid @RequestBody ValidationRetraitRequest request) {
        return ResponseEntity.ok(depotService.validerCodeRetrait(request.getCodeRetrait()));
    }
}
