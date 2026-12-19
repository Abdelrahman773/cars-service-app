using System.ComponentModel.DataAnnotations;

namespace CarsService.Api.Requests
{
    public class StoreRegisterRequest
    {
        [Required(ErrorMessage = "Name is required.")]
        [MinLength(3, ErrorMessage = "Name must be at least 3 characters.")]
        public required string Name { get; set; }

        [Required(ErrorMessage = "Email is required.")]
        [EmailAddress(ErrorMessage = "Enter a valid email address.")]
        public required string Email { get; set; }

        [Required(ErrorMessage = "Password is required.")]
        [MinLength(8, ErrorMessage = "Password must be at least 8 characters.")]
        public required string Password { get; set; }

        [Required(ErrorMessage = "Phone number is required.")]
        [Phone(ErrorMessage = "Enter a valid phone number.")]
        public required string Phone { get; set; }

        [Required(ErrorMessage = "Service address is required.")]
        [StringLength(50, ErrorMessage = "Service address must be 50 characters or fewer.")]
        public required string ServiceAddress { get; set; }

        [Required(ErrorMessage = "Service category is required.")]
        [StringLength(50, ErrorMessage = "Service category must be 50 characters or fewer.")]
        public required string ServiceCategory { get; set; }
    }
}
