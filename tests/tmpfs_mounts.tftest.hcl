mock_provider "aws" {
  mock_data "aws_region" {
    defaults = {
      region = "eu-west-1"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name           = "example"
  image          = "example:latest"
  desired_count  = 1
  ecs_subnet_ids = ["subnet-12345678"]
  role_policy    = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
  vpc_id         = "vpc-12345678"
}

run "no_linux_parameters_by_default" {
  command = plan

  assert {
    condition     = local.container_definition.linuxParameters == null
    error_message = "linuxParameters must be null without tmpfs_mounts, otherwise existing task definitions are replaced."
  }
}

run "renders_tmpfs_mounts" {
  command = plan

  variables {
    tmpfs_mounts = [
      { container_path = "/tmp", size = 128 },
      { container_path = "/run", size = 64, mount_options = ["noexec", "nosuid"] },
    ]
  }

  assert {
    condition = jsonencode(local.container_definition.linuxParameters) == jsonencode({
      tmpfs = [
        { containerPath = "/tmp", mountOptions = null, size = 128 },
        { containerPath = "/run", mountOptions = ["noexec", "nosuid"], size = 64 },
      ]
    })
    error_message = "Unexpected linuxParameters: ${jsonencode(local.container_definition.linuxParameters)}"
  }
}

run "windows_without_tmpfs" {
  command = plan

  variables {
    operating_system_family = "WINDOWS_SERVER_2022_CORE"
  }
}

run "rejects_tmpfs_on_windows" {
  command = plan

  variables {
    operating_system_family = "WINDOWS_SERVER_2022_CORE"
    tmpfs_mounts            = [{ container_path = "/tmp", size = 128 }]
  }

  expect_failures = [var.tmpfs_mounts]
}

run "rejects_relative_container_path" {
  command = plan

  variables {
    tmpfs_mounts = [{ container_path = "tmp", size = 128 }]
  }

  expect_failures = [var.tmpfs_mounts]
}

run "rejects_fractional_size" {
  command = plan

  variables {
    tmpfs_mounts = [{ container_path = "/tmp", size = 0.5 }]
  }

  expect_failures = [var.tmpfs_mounts]
}

run "rejects_zero_size" {
  command = plan

  variables {
    tmpfs_mounts = [{ container_path = "/tmp", size = 0 }]
  }

  expect_failures = [var.tmpfs_mounts]
}
