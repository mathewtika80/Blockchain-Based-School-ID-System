# 🎓 Blockchain-Based School ID System

A decentralized student identification system built on the Stacks blockchain using Clarity smart contracts. This system allows educational institutions to manage student records securely and transparently.

## 🌟 Features

- 📝 **Student Registration**: Register students with unique IDs tied to their blockchain address
- 👤 **Profile Management**: Store name, course, age, and status information
- 🔄 **Status Updates**: Track student status (active, inactive, graduated, suspended, transferred)
- 🏫 **Course Management**: Update student course information
- 🔐 **Admin Controls**: Secure admin-only functions for managing student data
- 📊 **Query Functions**: Retrieve student information by ID or principal address

## 🚀 Quick Start

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Blockchain-Based-School-ID-System
```

2. Initialize the Clarinet project (if not already done):
```bash
clarinet new .
```

3. Deploy the contract:
```bash
clarinet deploy
```

## 📖 Usage

### 👨‍💼 Admin Functions

#### Register a New Student
```clarity
(contract-call? .Blockchain-Based-School-ID-System register-student 
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE  ; student principal
  "John Doe"                                      ; name
  "Computer Science"                              ; course
  u20)                                           ; age
```

#### Update Student Status
```clarity
(contract-call? .Blockchain-Based-School-ID-System update-student-status u1 "graduated")
```

#### Update Student Course
```clarity
(contract-call? .Blockchain-Based-School-ID-System update-student-course u1 "Data Science")
```

#### Graduate a Student
```clarity
(contract-call? .Blockchain-Based-School-ID-System graduate-student u1)
```

#### Suspend a Student
```clarity
(contract-call? .Blockchain-Based-School-ID-System suspend-student u1)
```

#### Reactivate a Student
```clarity
(contract-call? .Blockchain-Based-School-ID-System reactivate-student u1)
```

### 🔍 Query Functions

#### Get Student Information by ID
```clarity
(contract-call? .Blockchain-Based-School-ID-System get-student u1)
```

#### Get Student Information by Principal
```clarity
(contract-call? .Blockchain-Based-School-ID-System get-student-by-principal 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

#### Check if Student is Active
```clarity
(contract-call? .Blockchain-Based-School-ID-System is-student-active u1)
```

#### Get Contract Information
```clarity
(contract-call? .Blockchain-Based-School-ID-System get-contract-info)
```

#### Get Total Student Count
```clarity
(contract-call? .Blockchain-Based-School-ID-System get-student-count)
```

## 📋 Student Status Types

- `active` - Currently enrolled student
- `inactive` - Temporarily inactive student
- `graduated` - Student has completed their studies
- `suspended` - Student is temporarily suspended
- `transferred` - Student has transferred to another institution

## 🔧 Testing

Run the test suite with:
```bash
clarinet test
```

## 🛡️ Security Features

- ✅ Admin-only access controls for sensitive operations
- ✅ Input validation for age (5-100 years) and status values
- ✅ Prevention of duplicate student registrations
- ✅ Immutable record keeping with blockchain timestamps

## 📊 Data Structure

Each student record contains:
- `name`: Student's full name (up to 50 characters)
- `course`: Current course of study (up to 30 characters)
- `age`: Student's age (5-100 years)
- `status`: Current enrollment status
- `registration-block`: Block height when registered
- `last-updated`: Block height of last update

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

This project is open source and available under the MIT License.

## 🆘 Support

For questions or issues, please open an issue on GitHub or contact the development team.

---

Built with ❤️ using Stacks and Clarity
