using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Authorization.Policy;

namespace CarsService.Api.Auth;

/// <summary>Policies.ApprovedProvider: the signed-in store owner's store must be Approved.</summary>
public sealed class ApprovedProviderRequirement : IAuthorizationRequirement
{
}

/// <summary>Looks at the store's status in the database (so an approval or a suspension counts at once).</summary>
public sealed class ApprovedProviderHandler : AuthorizationHandler<ApprovedProviderRequirement>
{
    private readonly ProviderAccountDb _db;

    public ApprovedProviderHandler(ProviderAccountDb db) => _db = db;

    protected override async Task HandleRequirementAsync(AuthorizationHandlerContext context, ApprovedProviderRequirement requirement)
    {
        CurrentUser me;
        try { me = CurrentUserService.From(context.User); }
        catch (UnauthorizedAccessException) { return; }

        if (me.Role != UserRole.Provider) return;

        var status = await _db.GetStatusAsync(me.Id);
        if (status?.ApprovalStatus == "Approved")
            context.Succeed(requirement);
    }
}

/// <summary>Sends a clear message when a store that is not approved tries a working-store action.</summary>
public sealed class StoreNotApprovedResultHandler : IAuthorizationMiddlewareResultHandler
{
    private readonly AuthorizationMiddlewareResultHandler _default = new();

    public async Task HandleAsync(RequestDelegate next, HttpContext context, AuthorizationPolicy policy, PolicyAuthorizationResult authorizeResult)
    {
        if (authorizeResult.Forbidden
            && authorizeResult.AuthorizationFailure?.FailedRequirements.OfType<ApprovedProviderRequirement>().Any() == true)
        {
            await AuthResponses.WriteAsync(context.Response, StatusCodes.Status403Forbidden,
                "Your store is not approved yet (or it is suspended), so you cannot do this now.");
            return;
        }

        await _default.HandleAsync(next, context, policy, authorizeResult);
    }
}
