package com.MonProjet.banque.controller;

import java.util.List;

import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.MonProjet.banque.dto.AdminDemandeCompteResponse;
import com.MonProjet.banque.service.DemandeCompteService;

@RestController
@RequestMapping("/api/admin/demandes")
public class AdminDemandeCompteController {
    private final DemandeCompteService demandeService;

    public AdminDemandeCompteController(DemandeCompteService demandeService) {
        this.demandeService = demandeService;
    }

    @GetMapping
    public List<AdminDemandeCompteResponse> listerDemandes() {
        return demandeService.listerDemandes();
    }

    @GetMapping("/{id}/document")
    public ResponseEntity<byte[]> lireDocument(@PathVariable Long id) {
        byte[] document = demandeService.lireDocument(id);
        boolean png = document.length >= 8
                && (document[0] & 0xff) == 0x89
                && (document[1] & 0xff) == 0x50
                && (document[2] & 0xff) == 0x4e
                && (document[3] & 0xff) == 0x47;
        MediaType contentType = png ? MediaType.IMAGE_PNG : MediaType.IMAGE_JPEG;
        return ResponseEntity.ok()
                .contentType(contentType)
                .cacheControl(CacheControl.noStore())
                .body(document);
    }

    @PostMapping("/{id}/approuver")
    public AdminDemandeCompteResponse approuver(@PathVariable Long id) {
        return demandeService.approuver(id);
    }

    @PostMapping("/{id}/refuser")
    public AdminDemandeCompteResponse refuser(@PathVariable Long id) {
        return demandeService.refuser(id);
    }
}
