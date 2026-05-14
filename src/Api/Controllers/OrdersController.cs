using Microsoft.AspNetCore.Mvc;

namespace Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Produces("application/json")]
public sealed class OrdersController : ControllerBase
{
    private static readonly List<OrderResponse> _store = new();
    private static readonly object _lock = new();

    /// <summary>Gets all orders</summary>
    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyList<OrderResponse>), StatusCodes.Status200OK)]
    public IActionResult GetAll()
    {
        lock (_lock)
        {
            return Ok(_store.AsReadOnly());
        }
    }

    /// <summary>Creates a new order</summary>
    [HttpPost]
    [ProducesResponseType(typeof(OrderResponse), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public IActionResult Create([FromBody] CreateOrderRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.CustomerName))
            return BadRequest(new { error = "CustomerName is required" });

        if (request.TotalAmount <= 0)
            return BadRequest(new { error = "TotalAmount must be greater than zero" });

        var order = new OrderResponse(
            Guid.NewGuid(),
            request.CustomerName,
            request.TotalAmount,
            "Pending",
            DateTime.UtcNow
        );

        lock (_lock)
        {
            _store.Add(order);
        }

        return CreatedAtAction(nameof(GetAll), new { id = order.Id }, order);
    }
}

public sealed record CreateOrderRequest(string CustomerName, decimal TotalAmount);

public sealed record OrderResponse(
    Guid Id,
    string CustomerName,
    decimal TotalAmount,
    string Status,
    DateTime CreatedAt
);
