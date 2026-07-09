package com.distributedplayer.scheduler;

import com.distributedplayer.service.RankingService;
import jakarta.annotation.PostConstruct;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
public class RankingScheduler {

    private static final Logger log = LoggerFactory.getLogger(RankingScheduler.class);
    private final RankingService rankingService;

    public RankingScheduler(RankingService rankingService) {
        this.rankingService = rankingService;
    }

    @PostConstruct
    public void populateIfEmpty() {
        var rankings = rankingService.getRankings();
        if (rankings.isEmpty()) return;

        for (var ranking : rankings) {
            var items = rankingService.getItems(ranking.getId(), 1);
            if (items.isEmpty()) {
                log.info("init: initial populate for ranking {}", ranking.getTypeKey());
                rankingService.rebuildRanking(ranking.getTypeKey());
            }
        }
    }

    @Scheduled(fixedRate = 3_600_000)
    public void updateHotRanking() {
        log.info("scheduler: rebuilding hot ranking");
        rankingService.rebuildRanking("hot");
    }

    @Scheduled(fixedRate = 1_800_000)
    public void updateNewRanking() {
        log.info("scheduler: rebuilding new ranking");
        rankingService.rebuildRanking("new");
    }

    @Scheduled(fixedRate = 600_000)
    public void updateRisingRanking() {
        log.info("scheduler: rebuilding rising ranking");
        rankingService.rebuildRanking("rising");
    }
}
