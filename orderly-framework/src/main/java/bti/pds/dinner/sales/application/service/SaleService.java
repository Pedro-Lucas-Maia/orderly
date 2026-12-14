package bti.pds.dinner.sales.application.service;

import bti.pds.dinner.sales.application.input.CreateSaleInput;
import bti.pds.dinner.sales.application.input.SaleItemInput;
import bti.pds.dinner.sales.application.output.SaleOutput;
import bti.pds.dinner.sales.domain.*;
import bti.pds.dinner.sales.domain.exception.InvalidSaleStateException;
import bti.pds.dinner.sales.domain.exception.InvalidSaleItemException;
import bti.pds.dinner.sales.domain.exception.SaleNotFoundException;
import bti.pds.dinner.sales.domain.exception.StoreUnavailableException;
import org.jspecify.annotations.NonNull;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;

@Service
public class SaleService {

    private final SaleRepository saleRepository;
    private final ProductRepository productRepository;
    private final StockRepository stockRepository;
    private final StoreAvailability storeAvailability;
    private final RecipeConsumptionService recipeConsumptionService;
    private final OrderPricingStrategy orderPricingStrategy;

    public SaleService(SaleRepository saleRepository, ProductRepository productRepository,
            StockRepository stockRepository, StoreAvailability storeAvailability,
            RecipeConsumptionService recipeConsumptionService, OrderPricingStrategy orderPricingStrategy) {
        this.saleRepository = saleRepository;
        this.productRepository = productRepository;
        this.stockRepository = stockRepository;
        this.storeAvailability = storeAvailability;
        this.recipeConsumptionService = recipeConsumptionService;
        this.orderPricingStrategy = orderPricingStrategy;
    }

    @Transactional
    public SaleOutput createSale(CreateSaleInput input) {
        validateInput(input);
        ensureStoreIsAvailable();

        Address address = Address.builder()
                .street(input.deliveryStreet())
                .number(input.deliveryNumber())
                .state(input.deliveryState())
                .city(input.deliveryCity())
                .neighborhood(input.deliveryNeighborhood())
                .zipCode(input.deliveryZipCode())
                .build();
        List<SaleItem> items = buildSaleItems(input.items());

        Sale sale = Sale.createNew(
                input.observation(),
                new UserId(input.userId()),
                address,
                items,
                orderPricingStrategy
        );

        Map<Long, Integer> totalConsumption = calculateTotalConsumption(input.items());
        validateStockAvailability(totalConsumption);
        deductStock(totalConsumption, "Sale #" + sale.getId().uuid(), sale.getId().uuid().toString());
        return SaleOutput.from(saleRepository.save(sale));
    }

    @Transactional(readOnly = true)
    public List<SaleOutput> listSales(SaleStatus saleStatus, LocalDateTime date) {
        return saleRepository.findAll(saleStatus, date)
                .stream()
                .map(SaleOutput::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public SaleOutput getSaleById(String saleIdStr) {
        SaleId saleId = new SaleId(UUID.fromString(saleIdStr));
        Sale sale = saleRepository.findById(saleId)
                .orElseThrow(() -> new SaleNotFoundException("Sale not found: " + saleIdStr));
        return SaleOutput.from(sale);
    }

    @Transactional(readOnly = true)
    public List<SaleOutput> ListSalesByUser(String userId) {
        return saleRepository.findByUserId(new UserId(UUID.fromString(userId)))
                .stream()
                .map(SaleOutput::from)
                .toList();
    }

    private void validateInput(CreateSaleInput input) {
        if (input == null || input.items() == null || input.items().isEmpty()) {
            throw new InvalidSaleItemException("A sale must contain at least one item.");
        }
    }

    private void ensureStoreIsAvailable() {
        if (!storeAvailability.isAvailableForOrders()) {
            throw new StoreUnavailableException();
        }
    }

    private @NonNull List<SaleItem> buildSaleItems(@NonNull List<SaleItemInput> items) {
        List<SaleItem> saleItems = new ArrayList<>();
        for (SaleItemInput itemReq : items) {
            BigDecimal currentPrice = productRepository.getCurrentPrice(itemReq.productId());
            saleItems.add(new SaleItem(itemReq.productId(), itemReq.quantity(), currentPrice));
        }
        return saleItems;
    }

    private Map<Long, Integer> calculateTotalConsumption(List<SaleItemInput> items) {
        Map<Long, Integer> totalConsumption = new HashMap<>();
        for (SaleItemInput itemReq : items) {
            recipeConsumptionService.accumulateConsumption(totalConsumption, itemReq.productId(), itemReq.quantity());
        }
        return totalConsumption;
    }

    private void validateStockAvailability(Map<Long, Integer> totalConsumption) {
        for (Map.Entry<Long, Integer> entry : totalConsumption.entrySet()) {
            Long stockItemId = entry.getKey();
            int requiredQuantity = entry.getValue();
            int currentBalance = stockRepository.getCurrentBalance(stockItemId);

            if (currentBalance < requiredQuantity) {
                throw new InvalidSaleStateException(
                        "Insufficient stock for item: " + stockItemId
                                + ". Required quantity: " + requiredQuantity);
            }
        }
    }

    private void deductStock(Map<Long, Integer> totalConsumption, String reason, String referenceId) {
        for (Map.Entry<Long, Integer> entry : totalConsumption.entrySet()) {
            stockRepository.deductStock(entry.getKey(), entry.getValue(), reason, referenceId);
        }
    }
}
